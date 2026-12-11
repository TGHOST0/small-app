import 'dart:async';
import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/reminder.dart';
import '../utils/settings_store.dart';

/// 通知服务：封装"到点提醒"的底层能力
/// - 后台系统通知：交给手机系统定时器，关掉 App 也能响
/// - 前台横幅：App 在前台时通过流（Stream）通知 UI 弹横幅
/// - 振动：随通知一起触发
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// 与原生通信的通道（用于跳转系统设置页）
  static const MethodChannel _channel = MethodChannel('reminder_app/native');

  /// 前台横幅事件流：UI 层监听它来显示自定义横幅
  final _bannerController = StreamController<Reminder>.broadcast();
  Stream<Reminder> get bannerStream => _bannerController.stream;

  /// 点击系统通知事件流：传回提醒 id
  final _selectedIdController = StreamController<int>.broadcast();
  Stream<int> get notificationTapStream => _selectedIdController.stream;

  Future<void> initialize() async {
    tz.initializeTimeZones();
    // 用北京时间，避免时刻偏差
    tz.setLocalLocation(tz.getLocation('Asia/Shanghai'));

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    // iOS 不在初始化时强行申请权限，改为勾选后台通知时按需申请
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null) {
          _selectedIdController.add(int.tryParse(payload) ?? -1);
        }
      },
    );

    // 提前创建通知渠道（创建渠道不需要权限，但避免部分机型定时通知不显示）
    //
    // 为什么每个场景都要"振动版 / 静音版"两个渠道？
    // 安卓 8.0 起，通知渠道里的振动开关优先级高于通知本身的参数，
    // 只把通知的 enableVibration 关掉是拦不住震动的，必须换到静音渠道才真正不震。
    if (Platform.isAndroid) {
      const channel = AndroidNotificationChannel(
        'reminder_channel',
        '工作提醒',
        description: '到点提醒你去做某件事',
        importance: Importance.max,
      );
      // 全屏弹窗单独一个渠道：fullScreenIntent 依赖渠道的 importance，
      // 且渠道属性创建后不可更改，故与普通通知分开，互不干扰
      const fullScreenChannel = AndroidNotificationChannel(
        'reminder_fullscreen_channel',
        '全屏提醒',
        description: '到点像来电一样弹出全屏提醒',
        importance: Importance.max,
      );
      // 静音版：全局振动关闭时走这两个渠道，保证一点震动都没有
      const quietChannel = AndroidNotificationChannel(
        'reminder_channel_quiet',
        '工作提醒（静音）',
        description: '到点提醒你去做某件事（不震动）',
        importance: Importance.max,
        enableVibration: false,
      );
      const quietFullScreenChannel = AndroidNotificationChannel(
        'reminder_fullscreen_channel_quiet',
        '全屏提醒（静音）',
        description: '到点像来电一样弹出全屏提醒（不震动）',
        importance: Importance.max,
        enableVibration: false,
      );
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(channel);
      await android?.createNotificationChannel(fullScreenChannel);
      await android?.createNotificationChannel(quietChannel);
      await android?.createNotificationChannel(quietFullScreenChannel);
    }
  }

  /// 按需申请通知权限：只有勾选了「后台系统通知」才在保存提醒时调用
  Future<bool> requestNotificationPermission() async {
    if (Platform.isAndroid) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          false;
    } else if (Platform.isIOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin>()
              ?.requestPermissions(alert: true, badge: true, sound: true) ??
          false;
    }
    return true;
  }

  /// 请求精确闹钟权限（安卓 12+，不授权可能晚几分钟）
  Future<bool> requestExactAlarmPermission() async {
    if (!Platform.isAndroid) return true;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.canScheduleExactNotifications() ?? true;
  }

  /// 跳转系统精确闹钟设置页（安卓 12+），由原生 MainActivity 实现
  Future<void> openExactAlarmSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openExactAlarmSettings');
    } on PlatformException {
      // 老版本安卓没有该设置页，忽略
    }
  }

  /// 查询是否已获得"全屏通知"权限（安卓 14 / API 34+）。
  /// 返回 null 表示系统版本较低，无需该权限。
  Future<bool?> canUseFullScreenIntent() async {
    if (!Platform.isAndroid) return null;
    try {
      return await _channel.invokeMethod<bool>('canUseFullScreenIntent');
    } on PlatformException {
      return null;
    }
  }

  /// 跳转"全屏通知"授权页（安卓 14+），由原生 MainActivity 实现
  Future<void> openFullScreenIntentSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openFullScreenIntentSettings');
    } on PlatformException {
      // 老版本安卓没有该设置页，忽略
    }
  }

  /// 一条提醒对应的所有系统通知 id。
  /// 以提醒主键 id 为基数，各提醒的 id 空间互不重叠：
  /// - 单次 / 每天 / 每周：1 个 id = base
  /// - 自定义周几：每个选中星期一个 id = base * 100 + weekday(1-7)
  List<int> _idsFor(Reminder reminder) {
    final base = reminder.id ?? reminder.title.hashCode.abs();
    if (reminder.repeatRule == 'custom' && reminder.customWeekdays.isNotEmpty) {
      return reminder.customWeekdays.map((w) => base * 100 + (w + 1)).toList();
    }
    return [base];
  }

  /// 为一条提醒注册定时
  Future<void> schedule(Reminder reminder) async {
    // 先清理该提醒的旧定时，避免重复注册残留（编辑/稍后提醒时尤为关键）
    await cancelFor(reminder);

    // 纯前台弹窗（没勾通知/振动/全屏）不需要注册系统定时
    if (!reminder.notificationEnabled &&
        !reminder.vibrationEnabled &&
        !reminder.fullScreenEnabled) {
      return;
    }

    final tzTime = tz.TZDateTime.from(reminder.triggerTime, tz.local);

    // 振动不再逐条设置，统一由设置页的「全局振动」开关控制
    final vibrationOn = await SettingsStore().getGlobalVibration();
    final isFullScreen = reminder.fullScreenEnabled;
    // 全局关振动时改走静音渠道，否则安卓 8+ 渠道优先级会让通知照震不误
    final channelId = isFullScreen
        ? (vibrationOn
            ? 'reminder_fullscreen_channel'
            : 'reminder_fullscreen_channel_quiet')
        : (vibrationOn ? 'reminder_channel' : 'reminder_channel_quiet');

    final androidDetails = AndroidNotificationDetails(
      channelId,
      isFullScreen ? '全屏提醒' : '工作提醒',
      channelDescription: isFullScreen
          ? '到点像来电一样弹出全屏提醒'
          : '到点提醒你去做某件事',
      importance: Importance.max,
      priority: Priority.max,
      // 核心：让通知以全屏 Intent 弹出，盖住锁屏/当前页面
      fullScreenIntent: isFullScreen,
      vibrationPattern: vibrationOn
          ? Int64List.fromList(<int>[0, 500, 200, 500])
          : null,
      enableVibration: vibrationOn,
    );
    const iosDetails = DarwinNotificationDetails();
    final details =
        NotificationDetails(android: androidDetails, iOS: iosDetails);

    final ids = _idsFor(reminder);

    // 自定义周几：为每个选中的星期各注册一条"每周同一星期几同一时刻"的定时
    if (reminder.repeatRule == 'custom' && reminder.customWeekdays.isNotEmpty) {
      for (int i = 0; i < ids.length; i++) {
        final weekday = reminder.customWeekdays[i]; // 0=周一
        final nextDate = _nextWeekdayDateTime(reminder.triggerTime, weekday);
        final tzDate = tz.TZDateTime.from(nextDate, tz.local);
        await _plugin.zonedSchedule(
          id: ids[i],
          title: '提醒',
          body: reminder.title,
          scheduledDate: tzDate,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          payload: reminder.id?.toString(),
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      }
      return;
    }

    // 单次 / 每天 / 每周：一条定时，靠 matchDateTimeComponents 让系统重复
    await _plugin.zonedSchedule(
      id: ids.first,
      title: '提醒',
      body: reminder.title,
      scheduledDate: tzTime,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: reminder.id?.toString(),
      matchDateTimeComponents: _matchComponent(reminder.repeatRule),
    );
  }

  /// 计算 base 时刻之后、指定星期几（0=周一）的最近一个日期时间，时分沿用 base
  DateTime _nextWeekdayDateTime(DateTime base, int weekday) {
    final target = weekday + 1; // 转成 DateTime.weekday（1=周一 ... 7=周日）
    int delta = (target - base.weekday) % 7;
    if (delta < 0) delta += 7;
    return DateTime(
      base.year,
      base.month,
      base.day + delta,
      base.hour,
      base.minute,
    );
  }

  /// 重复规则 -> 系统重复组件
  DateTimeComponents? _matchComponent(String rule) {
    switch (rule) {
      case 'daily':
        return DateTimeComponents.time;
      case 'weekly':
        return DateTimeComponents.dayOfWeekAndTime;
      default:
        return null;
    }
  }

  /// 取消一条提醒的所有系统定时（含自定义周几生成的多个 id）
  /// 注意：部分新版安卓（如 Android 17）上 flutter_local_notifications 的
  /// cancel 内部读取旧定时时会抛 "Missing type parameter"，这里逐个吞掉异常，
  /// 绝不让取消失败阻断后续的新定时注册（否则通知/全屏弹窗全部失效）。
  Future<void> cancelFor(Reminder reminder) async {
    for (final id in _idsFor(reminder)) {
      try {
        await _plugin.cancel(id: id);
      } catch (e) {
        debugPrint('[cancelFor] 取消定时 $id 失败（忽略）: $e');
      }
    }
  }

  /// 按 id 取消（delete 时可能只有 id，用基数兜底）
  Future<void> cancel(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('[cancel] 取消定时 $id 失败（忽略）: $e');
    }
  }

  /// App 在前台到点：通知 UI 弹横幅
  void fireForegroundBanner(Reminder reminder) {
    _bannerController.add(reminder);
  }
}
