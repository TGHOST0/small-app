import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:provider/provider.dart';

import '../models/reminder.dart';
import '../providers/reminder_provider.dart';
import '../utils/settings_store.dart';
import '../widgets/banner_overlay.dart';
import '../widgets/update_notice_dialog.dart';
import 'edit_page.dart';
import 'settings_page.dart';

/// 首页：提醒列表，按时间分组，右上角新建入口
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _store = SettingsStore();

  // 长按多选：2 秒触发。_hintTimer 用于 0.5 秒时轻震提示"已进入长按"
  Timer? _longPressTimer;
  Timer? _hintTimer;
  Offset? _pressOrigin;
  bool _longPressFired = false; // 长按已触发，屏蔽随后的那次点击（避免跳进编辑页）

  @override
  void initState() {
    super.initState();
    // 监听横幅与通知点击（用 addPostFrameCallback 保证 context 可用）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<ReminderProvider>();
      provider.bannerStream.listen((reminder) {
        if (!mounted) return;
        BannerOverlay.show(
          context: context,
          reminder: reminder,
          onReceived: () => provider.markDone(reminder.id ?? 0),
          onSnooze: () async {
            final minutes = await _store.getSnoozeMinutes();
            provider.snooze(reminder.id ?? 0, minutes);
          },
        );
      });
      provider.notificationTapStream.listen((id) {
        // 点通知：弹出这条提醒的操作框
        if (!mounted || id <= 0) return;
        _showTapDialog(context, id);
      });

      // 首次运行 / 版本号变化后，弹出更新说明
      _checkUpdateNotice();
    });
  }

  /// 首次运行或版本升级后展示更新说明弹窗（内容来自 assets/release_notes.md）
  Future<void> _checkUpdateNotice() async {
    final store = SettingsStore();
    if (!await UpdateNoticeDialog.shouldShow(store)) return;
    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const UpdateNoticeDialog(),
    );
  }

  void _showTapDialog(BuildContext context, int id) {
    final provider = context.read<ReminderProvider>();
    final matched = provider.reminders.where((r) => r.id == id).toList();
    if (matched.isEmpty) return;
    final reminder = matched.first;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('提醒'),
        content: Text(reminder.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
          TextButton(
            onPressed: () {
              provider.markDone(id);
              Navigator.pop(context);
            },
            child: FutureBuilder<String>(
              future: _store.getButton1Text(),
              builder: (_, snap) => Text(snap.data ?? '收到'),
            ),
          ),
          TextButton(
            onPressed: () async {
              final minutes = await _store.getSnoozeMinutes();
              provider.snooze(id, minutes);
              if (mounted) Navigator.pop(context);
            },
            child: FutureBuilder<String>(
              future: _store.getButton2Text(),
              builder: (_, snap) => Text(snap.data ?? '稍后提醒我'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReminderProvider>();

    // 按时间分组：进行中 / 今天晚些 / 以后（与多选面板共用同一套规则）
    final groups = _groupReminders(provider.reminders);
    final ongoing = groups['进行中']!;
    final today = groups['今天晚些']!;
    final later = groups['以后']!;
    final done = groups['已完成']!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('提醒'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsPage()),
            ),
          ),
        ],
      ),
      body: provider.reminders.isEmpty
          ? const Center(
              child: Text('还没有提醒，点右上角 + 添加一个',
                  style: TextStyle(color: Colors.grey)),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _section('进行中', ongoing, provider),
                _section('今天晚些', today, provider),
                _section('以后', later, provider),
                if (done.isNotEmpty) _section('已完成', done, provider),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EditPage()),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _section(String title, List<Reminder> items, ReminderProvider provider) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(title,
              style: const TextStyle(fontSize: 13, color: Colors.grey)),
        ),
        ...items.map((r) => _card(r, provider)),
      ],
    );
  }

  Widget _card(Reminder r, ReminderProvider provider) {
    // Slidable：左滑露出「删除」按钮并停住（Dismissible 做不到停住，松手即消失）
    return Slidable(
      key: ValueKey(r.id),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.3,
        children: [
          SlidableAction(
            onPressed: (_) => _confirmDelete(r),
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
            icon: Icons.delete,
            label: '删除',
          ),
        ],
      ),
      // Listener 只监听原始指针事件，不参与手势竞争，
      // 这样长按检测与左滑滑动可以并存（滑动时取消长按计时）
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _startPress,
        onPointerMove: _movePress,
        onPointerUp: (_) => _endPress(),
        onPointerCancel: (_) => _endPress(),
        child: Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: r.isDone ? Colors.grey : Colors.blue,
              child: Icon(
                r.isDone ? Icons.check : Icons.notifications_none,
                color: Colors.white,
                size: 18,
              ),
            ),
            title: Text(
              r.title,
              style: TextStyle(
                decoration: r.isDone ? TextDecoration.lineThrough : null,
              ),
            ),
            subtitle:
                Text('${_formatReminderTime(r.displayTime)} · ${r.remainingText}'),
            onTap: () => _openEdit(r),
          ),
        ),
      ),
    );
  }

  /// 点击卡片进编辑页；若刚才是长按触发多选，则吞掉这一次点击
  void _openEdit(Reminder r) {
    if (_longPressFired) {
      _longPressFired = false;
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EditPage(reminder: r)),
    );
  }

  // ---------- 长按 2 秒：进入多选 ----------

  void _startPress(PointerDownEvent e) {
    _pressOrigin = e.position;
    _longPressFired = false;
    _cancelPressTimers();

    // 按住 0.5 秒轻震一下，提示"已进入长按"
    _hintTimer = Timer(const Duration(milliseconds: 500), () {
      _hapticIfEnabled(HapticFeedback.selectionClick);
    });

    // 满 2 秒触发多选面板
    _longPressTimer = Timer(const Duration(seconds: 2), () {
      _longPressFired = true;
      _openBatchSheet();
      _hapticIfEnabled(HapticFeedback.mediumImpact);
    });
  }

  /// 震动前实时读取设置开关，保证在设置页改完立即生效（不缓存到内存）
  Future<void> _hapticIfEnabled(Future<void> Function() action) async {
    try {
      if (await _store.getLongPressHaptic()) {
        await action();
      }
    } catch (_) {
      // 读取失败不打断手势流程
    }
  }

  /// 按住期间发生位移（用户想滑动）则取消长按计时
  void _movePress(PointerMoveEvent e) {
    final origin = _pressOrigin;
    if (origin == null) return;
    if ((e.position - origin).distance > 12) {
      _cancelPressTimers();
    }
  }

  void _endPress() {
    _cancelPressTimers();
  }

  void _cancelPressTimers() {
    _hintTimer?.cancel();
    _hintTimer = null;
    _longPressTimer?.cancel();
    _longPressTimer = null;
  }

  @override
  void dispose() {
    _cancelPressTimers();
    super.dispose();
  }

  /// 打开多选面板
  Future<void> _openBatchSheet() async {
    final provider = context.read<ReminderProvider>();
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _BatchSelectSheet(provider: provider),
    );
  }

  /// 单条删除：点左滑露出的删除按钮后才弹确认框
  Future<void> _confirmDelete(Reminder r) async {
    final provider = context.read<ReminderProvider>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('删除提醒'),
        content: Text('是否删除「${r.title}」事件？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await provider.delete(r.id ?? 0);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已删除提醒')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('删除失败：$e')),
        );
      }
    }
  }

}

/// 统一的时间展示格式：「周五 18:42」
String _formatReminderTime(DateTime t) {
  final weekday = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'][t.weekday - 1];
  return '$weekday ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

/// 按时间把提醒分组：进行中 / 今天晚些 / 以后 / 已完成
/// 首页与多选面板共用同一套规则，避免两处判断不一致
Map<String, List<Reminder>> _groupReminders(List<Reminder> items) {
  final now = DateTime.now();
  bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  return {
    '进行中': items
        .where((r) => !r.isDone && r.displayTime.isBefore(now))
        .toList(),
    '今天晚些': items
        .where((r) =>
            !r.isDone &&
            r.displayTime.isAfter(now) &&
            sameDay(r.displayTime, now))
        .toList(),
    '以后': items
        .where((r) =>
            !r.isDone &&
            r.displayTime.isAfter(now) &&
            !sameDay(r.displayTime, now))
        .toList(),
    '已完成': items.where((r) => r.isDone).toList(),
  };
}

/// 长按 2 秒弹出的多选面板：按分组列出提醒，带复选框，全选 / 反选 / 批量删除
class _BatchSelectSheet extends StatefulWidget {
  final ReminderProvider provider;
  const _BatchSelectSheet({required this.provider});

  @override
  State<_BatchSelectSheet> createState() => _BatchSelectSheetState();
}

class _BatchSelectSheetState extends State<_BatchSelectSheet> {
  final Set<int> _selected = {};

  @override
  Widget build(BuildContext context) {
    final all = widget.provider.reminders;
    final groups = _groupReminders(all);

    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('选择提醒',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w500)),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      for (final r in all) {
                        _selected.add(r.id ?? 0);
                      }
                    }),
                    child: const Text('全选'),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      for (final r in all) {
                        final id = r.id ?? 0;
                        if (!_selected.remove(id)) _selected.add(id);
                      }
                    }),
                    child: const Text('反选'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 8),
                children: [
                  for (final entry in groups.entries)
                    if (entry.value.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
                        child: Text(entry.key,
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey)),
                      ),
                      ...entry.value.map((r) {
                        final id = r.id ?? 0;
                        return CheckboxListTile(
                          dense: true,
                          value: _selected.contains(id),
                          title: Text(
                            r.title,
                            style: TextStyle(
                              decoration: r.isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: Text(
                              '${_formatReminderTime(r.displayTime)} · ${r.remainingText}'),
                          onChanged: (v) => setState(() {
                            if (v == true) {
                              _selected.add(id);
                            } else {
                              _selected.remove(id);
                            }
                          }),
                        );
                      }),
                    ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _selected.isEmpty ? null : _confirmBatchDelete,
                  child: Text(_selected.isEmpty
                      ? '删除所选'
                      : '删除所选（${_selected.length}）'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 批量删除：二次确认后逐条删除（每条都会同步取消它自己的系统定时）
  Future<void> _confirmBatchDelete() async {
    final ids = _selected.toList();
    if (ids.isEmpty) return;
    final targets = widget.provider.reminders
        .where((r) => _selected.contains(r.id ?? 0))
        .map((r) => r.title)
        .toList();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('删除 ${ids.length} 条提醒'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('确定删除以下提醒吗？'),
            const SizedBox(height: 8),
            ...targets.take(5).map((t) => Text('· $t')),
            if (targets.length > 5) Text('· 等 ${targets.length} 条'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    for (final id in ids) {
      await widget.provider.delete(id);
    }
    if (!mounted) return;
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(content: Text('已删除 ${ids.length} 条提醒')),
    );
  }
}
