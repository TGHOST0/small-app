/// 提醒数据模型
/// 一条提醒 = 要做什么 + 什么时候提醒 + 怎么提醒 + 是否重复
class Reminder {
  final int? id; // 数据库主键，新增时为 null
  final String title; // 提醒内容
  final DateTime triggerTime; // 提醒时间点

  // 重复规则：none / daily / weekly / custom（custom 用 customWeekdays 存 0-6）
  final String repeatRule;
  final List<int> customWeekdays; // 自定义周几，0=周一 ... 6=周日

  // 提醒方式：独立开关，可多选，至少选一个
  final bool popUpEnabled; // 前台横幅弹窗
  final bool notificationEnabled; // 后台系统通知
  final bool vibrationEnabled; // 振动
  final bool fullScreenEnabled; // 全屏弹窗（像来电一样盖住当前页面/锁屏）

  final bool isDone; // 是否已完成

  const Reminder({
    this.id,
    required this.title,
    required this.triggerTime,
    this.repeatRule = 'none',
    this.customWeekdays = const [],
    this.popUpEnabled = true,
    this.notificationEnabled = false,
    this.vibrationEnabled = false,
    this.fullScreenEnabled = false,
    this.isDone = false,
  });

  /// 数据库 map -> 对象
  factory Reminder.fromMap(Map<String, dynamic> map) {
    return Reminder(
      id: map['id'] as int?,
      title: map['title'] as String,
      // 数据库存毫秒时间戳，读出来转回 DateTime
      triggerTime: DateTime.fromMillisecondsSinceEpoch(map['trigger_time'] as int),
      repeatRule: map['repeat_rule'] as String? ?? 'none',
      // 数据库用逗号分隔字符串存周几，如 "0,2,5"
      customWeekdays: (map['custom_weekdays'] as String?)
              ?.split(',')
              .where((s) => s.isNotEmpty)
              .map((s) => int.parse(s))
              .toList() ??
          const [],
      popUpEnabled: (map['popup_enabled'] as int?) == 1,
      notificationEnabled: (map['notification_enabled'] as int?) == 1,
      vibrationEnabled: (map['vibration_enabled'] as int?) == 1,
      fullScreenEnabled: (map['fullscreen_enabled'] as int?) == 1,
      isDone: (map['is_done'] as int?) == 1,
    );
  }

  /// 对象 -> 数据库 map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'trigger_time': triggerTime.millisecondsSinceEpoch,
      'repeat_rule': repeatRule,
      'custom_weekdays': customWeekdays.join(','),
      'popup_enabled': popUpEnabled ? 1 : 0,
      'notification_enabled': notificationEnabled ? 1 : 0,
      'vibration_enabled': vibrationEnabled ? 1 : 0,
      'fullscreen_enabled': fullScreenEnabled ? 1 : 0,
      'is_done': isDone ? 1 : 0,
    };
  }

  /// 复制并修改部分字段（用于标记完成、稍后提醒）
  Reminder copyWith({
    int? id,
    String? title,
    DateTime? triggerTime,
    String? repeatRule,
    List<int>? customWeekdays,
    bool? popUpEnabled,
    bool? notificationEnabled,
    bool? vibrationEnabled,
    bool? fullScreenEnabled,
    bool? isDone,
  }) {
    return Reminder(
      id: id ?? this.id,
      title: title ?? this.title,
      triggerTime: triggerTime ?? this.triggerTime,
      repeatRule: repeatRule ?? this.repeatRule,
      customWeekdays: customWeekdays ?? this.customWeekdays,
      popUpEnabled: popUpEnabled ?? this.popUpEnabled,
      notificationEnabled: notificationEnabled ?? this.notificationEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      fullScreenEnabled: fullScreenEnabled ?? this.fullScreenEnabled,
      isDone: isDone ?? this.isDone,
    );
  }

  /// 用于列表展示与分组的"下次触发时间"：
  /// - 已完成：保留原始时间，维持历史记录语义
  /// - 单次提醒：就是 triggerTime
  /// - 重复提醒：取当前时刻之后的下一次触发时间；
  ///   否则会出现"卡片显示创建时的日期、实际却按选中日响"的不一致
  DateTime get displayTime =>
      isDone ? triggerTime : nextTriggerAfter(DateTime.now());

  /// 距离触发还有多久的可读文字（如"还有 2 分钟"）
  String get remainingText {
    final diff = displayTime.difference(DateTime.now()).inMinutes;
    if (diff < 0) return '已过期';
    if (diff == 0) return '即将提醒';
    if (diff < 60) return '$diff 分钟后';
    if (diff < 1440) return '${diff ~/ 60} 小时后';
    return '${diff ~/ 1440} 天后';
  }

  /// 是否重复提醒
  bool get isRepeating => repeatRule != 'none';

  /// 计算在 [after] 时刻之后的下一次触发时间。
  /// 单次提醒直接返回 triggerTime；重复提醒按规则往后推算。
  /// 用于前台弹窗判断"这一轮是否刚到点"，也用于点收到后的续排。
  DateTime nextTriggerAfter(DateTime after) {
    switch (repeatRule) {
      case 'daily':
        var t = triggerTime;
        // 最多往后推 366 天，防止异常数据导致死循环
        for (int i = 0; i < 366 && !t.isAfter(after); i++) {
          t = t.add(const Duration(days: 1));
        }
        return t;
      case 'weekly':
        var t = triggerTime;
        for (int i = 0; i < 60 && !t.isAfter(after); i++) {
          t = t.add(const Duration(days: 7));
        }
        return t;
      case 'custom':
        if (customWeekdays.isEmpty) return triggerTime;
        var t = DateTime(
          triggerTime.year,
          triggerTime.month,
          triggerTime.day,
          triggerTime.hour,
          triggerTime.minute,
        );
        // customWeekdays: 0=周一 ... 6=周日；DateTime.weekday: 1=周一 ... 7=周日
        for (int i = 0; i < 366; i++) {
          if (t.isAfter(after) && customWeekdays.contains(t.weekday - 1)) {
            return t;
          }
          t = t.add(const Duration(days: 1));
        }
        return triggerTime;
      default:
        return triggerTime;
    }
  }
}
