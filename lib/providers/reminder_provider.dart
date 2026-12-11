import 'dart:async';

import 'package:flutter/foundation.dart';

import '../db/db_helper.dart';
import '../models/reminder.dart';
import '../services/notification_service.dart';

/// 状态管理层：连接 UI 与 数据库/通知服务
/// UI 只跟它打交道，不直接碰数据库和通知插件
///
/// 关键原则：**数据持久化优先**。
/// 通知插件（申请权限 / 取消定时 / 注册定时）属于"增强功能"，
/// 任何失败都只能记日志，绝不能阻断数据库的增删改，
/// 否则就会出现"改不了、删不掉"这种核心功能被附属功能拖垮的问题。
class ReminderProvider with ChangeNotifier {
  final DbHelper _db = DbHelper();
  final NotificationService _notification = NotificationService();

  List<Reminder> _reminders = [];
  List<Reminder> get reminders => List.unmodifiable(_reminders);

  bool _initialized = false;
  Timer? _foregroundTicker;

  /// 前台已弹过的提醒标记，避免 10 秒轮询在触发窗口内重复弹同一条
  /// key = id + 触发时刻毫秒，snooze 或续排后触发时刻变化，会自动允许再弹
  final Set<String> _firedKeys = <String>{};

  /// App 启动时调用：读数据库 + 启动前台轮询
  Future<void> init() async {
    if (_initialized) return;
    // 通知服务已在 main() 里初始化过了，这里只做数据加载和前台轮询
    await refresh();
    await _foregroundTickerInit();
    _initialized = true;
  }

  Future<void> refresh() async {
    _reminders = await _db.queryAll();
    notifyListeners();
  }

  /// 安全执行"通知类"操作：失败只记录日志，绝不影响数据与 UI
  Future<void> _safeNotify(Future<void> Function() action, String tag) async {
    try {
      await action();
    } catch (e, st) {
      // release 包里不会显示，但可保证流程继续；用户可在 UI 看到操作成功
      debugPrint('[$tag] 通知操作失败（不影响数据）: $e\n$st');
    }
  }

  /// 按需申请通知权限（只有勾选了后台通知才申请），同样做安全包装
  Future<void> _requestPermissionIfNeeded(Reminder r) async {
    if (!r.notificationEnabled) return;
    await _safeNotify(
      () async => await _notification.requestNotificationPermission(),
      'requestPermission',
    );
  }

  /// 新增提醒：先落库 -> 再按需申请权限 -> 注册定时 -> 刷新 UI
  Future<void> add(Reminder reminder) async {
    // 1) 数据先落库（核心，必须成功）
    final id = await _db.insert(reminder);
    final saved = reminder.copyWith(id: id);

    // 2) 通知是增强项，失败不影响已落库的数据
    await _requestPermissionIfNeeded(saved);
    await _safeNotify(() => _notification.schedule(saved), 'add/schedule');

    await refresh();
  }

  /// 编辑提醒：先落库 -> 再取消旧定时/注册新定时
  /// 顺序调整：以前是先取消通知再写库，取消一旦抛异常，整个编辑就失效。
  Future<void> update(Reminder reminder) async {
    // 1) 取库中旧记录（用于判断旧的重复规则/周几，取消对应的一批定时 id）
    final old = _reminders.firstWhere(
      (x) => x.id == reminder.id,
      orElse: () => reminder,
    );

    // 2) 数据先落库（核心，必须成功，不受任何通知操作影响）
    await _db.update(reminder);

    // 3) 通知更新：取消旧定时 + 注册新定时，均做安全包装
    await _safeNotify(() => _notification.cancelFor(old), 'update/cancelOld');
    if (!reminder.isDone) {
      await _requestPermissionIfNeeded(reminder);
      await _safeNotify(
        () => _notification.schedule(reminder),
        'update/schedule',
      );
    }

    await refresh();
  }

  /// 删除提醒：先删库 -> 再取消定时（失败也不影响删除结果）
  Future<void> delete(int id) async {
    // 1) 取旧记录用于取消其所有定时 id（含自定义周几的多个 id）
    final old = _reminders.firstWhere(
      (x) => x.id == id,
      orElse: () => Reminder(title: '', triggerTime: DateTime.now(), id: id),
    );

    // 2) 先删库（核心，必须成功）
    await _db.delete(id);

    // 3) 再清理定时，失败只记日志
    await _safeNotify(() => _notification.cancelFor(old), 'delete/cancelFor');
    await _safeNotify(() => _notification.cancel(id), 'delete/cancelBase');

    await refresh();
  }

  /// 点【收到】：
  /// - 重复提醒：算出下一次触发时间续排，不标记完成（提醒继续有效）
  /// - 单次提醒：标记完成并取消定时
  Future<void> markDone(int id) async {
    final r = _reminders.firstWhere((x) => x.id == id);
    if (r.isRepeating) {
      final next = r.nextTriggerAfter(DateTime.now());
      final updated = r.copyWith(triggerTime: next);
      await _db.update(updated);
      // schedule 内部会先取消该提醒的旧定时（含 custom 的多个 id）
      await _safeNotify(
        () => _notification.schedule(updated),
        'markDone/reschedule',
      );
    } else {
      await _db.update(r.copyWith(isDone: true));
      await _safeNotify(() => _notification.cancelFor(r), 'markDone/cancel');
    }
    await refresh();
  }

  /// 点【稍后提醒我】：延后 N 分钟再提醒
  Future<void> snooze(int id, int minutes) async {
    final r = _reminders.firstWhere((x) => x.id == id);
    final later = DateTime.now().add(Duration(minutes: minutes));
    final updated = r.copyWith(triggerTime: later, isDone: false);
    await _db.update(updated);
    await _safeNotify(() => _notification.cancelFor(r), 'snooze/cancel');
    await _safeNotify(() => _notification.schedule(updated), 'snooze/schedule');
    await refresh();
  }

  /// 前台轮询：每 10 秒检查有没有刚到点的提醒（App 开着时弹横幅）
  /// - 用 nextTriggerAfter 推算重复提醒本轮时刻，做到每天/每周/自定义周几都能弹
  /// - 用 _firedKeys 去重，同一轮只弹一次；触发窗口放宽到 60 秒减少漏弹
  Future<void> _foregroundTickerInit() async {
    _foregroundTicker?.cancel();
    _foregroundTicker = Timer.periodic(const Duration(seconds: 10), (_) {
      final now = DateTime.now();
      for (final r in _reminders) {
        if (r.isDone) continue;
        if (!r.popUpEnabled) continue;

        // 只看"最近的应触发时刻"刚过去不久的情况
        final due = r.nextTriggerAfter(
          now.subtract(const Duration(seconds: 60)),
        );
        final diff = now.difference(due).inSeconds;
        if (diff < 0 || diff > 60) continue;

        final key = '${r.id}_${due.millisecondsSinceEpoch}';
        if (_firedKeys.contains(key)) continue;
        _firedKeys.add(key);
        // 防止长期运行后无限增长，超过 300 条清理最早的
        if (_firedKeys.length > 300) {
          _firedKeys.clear();
          _firedKeys.add(key);
        }
        _notification.fireForegroundBanner(r);
      }
    });
  }

  /// 监听系统通知点击，供 UI 跳转详情
  Stream<int> get notificationTapStream => _notification.notificationTapStream;

  /// 监听前台横幅事件，供 UI 显示横幅
  Stream<Reminder> get bannerStream => _notification.bannerStream;

  @override
  void dispose() {
    _foregroundTicker?.cancel();
    super.dispose();
  }
}
