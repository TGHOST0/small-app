import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/reminder.dart';
import '../providers/reminder_provider.dart';

/// 新建 / 编辑提醒页
class EditPage extends StatefulWidget {
  final Reminder? reminder; // 传 null = 新建，传值 = 编辑
  const EditPage({super.key, this.reminder});

  @override
  State<EditPage> createState() => _EditPageState();
}

class _EditPageState extends State<EditPage> {
  final _titleController = TextEditingController();
  final _customMinutesController = TextEditingController();

  late DateTime _triggerTime;
  late String _repeatRule;
  late List<int> _customWeekdays;
  late bool _popup;
  late bool _notification;
  late bool _fullScreen;

  int? _selectedQuickIndex; // 选中的快捷档位下标
  bool _useCustomDuration = false; // 是否用自定义时长
  // 自定义时长的单位：分钟 / 小时 / 天
  static const _durationUnits = ['分钟', '小时', '天'];
  String _durationUnit = '分钟';

  static const _quickOptions = [
    ('1 分钟', 1),
    ('2 分钟', 2),
    ('5 分钟', 5),
    ('30 分钟', 30),
    ('1 小时', 60),
    ('明天', 1440),
  ];

  @override
  void initState() {
    super.initState();
    final r = widget.reminder;
    _titleController.text = r?.title ?? '';
    _triggerTime = r?.triggerTime ?? DateTime.now().add(const Duration(minutes: 5));
    _repeatRule = r?.repeatRule ?? 'none';
    _customWeekdays = List<int>.from(r?.customWeekdays ?? []);
    _popup = r?.popUpEnabled ?? true;
    _notification = r?.notificationEnabled ?? false;
    _fullScreen = r?.fullScreenEnabled ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _customMinutesController.dispose();
    super.dispose();
  }

  /// 点击快捷时间档位
  void _pickQuick(int index, int minutes) {
    setState(() {
      _selectedQuickIndex = index;
      _useCustomDuration = false;
      _triggerTime = DateTime.now().add(Duration(minutes: minutes));
    });
  }

  /// 打开系统日期时间选择器
  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _triggerTime,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_triggerTime),
    );
    if (time == null) return;
    setState(() {
      _selectedQuickIndex = null;
      _useCustomDuration = false;
      _triggerTime = DateTime(
        date.year, date.month, date.day, time.hour, time.minute,
      );
    });
  }

  /// 保存
  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请填写提醒内容')),
      );
      return;
    }

    // 自定义时长：输入数字 + 单位（分钟/小时/天），统一换算成分钟
    if (_useCustomDuration) {
      final value = int.tryParse(_customMinutesController.text) ?? 0;
      if (value <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('请输入有效的数字')),
        );
        return;
      }
      final factor = _durationUnit == '天'
          ? 1440
          : (_durationUnit == '小时' ? 60 : 1);
      _triggerTime = DateTime.now().add(Duration(minutes: value * factor));
    }

    // 三种提醒方式至少选一个（振动已改为设置页的全局开关，不在这里设置）
    if (!_popup && !_notification && !_fullScreen) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('至少要选一种提醒方式')),
      );
      return;
    }
    // 全屏弹窗靠系统通知拉起，勾选时强制打开后台通知
    if (_fullScreen) _notification = true;

    final reminder = Reminder(
      id: widget.reminder?.id,
      title: title,
      triggerTime: _triggerTime,
      repeatRule: _repeatRule,
      customWeekdays: _customWeekdays,
      popUpEnabled: _popup,
      notificationEnabled: _notification,
      // 振动已改为设置页的全局开关控制，这里不再逐条设置
      vibrationEnabled: false,
      fullScreenEnabled: _fullScreen,
    );

    final provider = context.read<ReminderProvider>();
    final isNew = widget.reminder == null;
    try {
      if (isNew) {
        await provider.add(reminder);
      } else {
        await provider.update(reminder);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isNew ? '已添加提醒' : '已保存修改')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败：$e')),
        );
      }
    }
  }

  /// 删除当前提醒（带二次确认，结果可见）
  Future<void> _deleteCurrent() async {
    final id = widget.reminder?.id;
    if (id == null) return;
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('删除提醒'),
            content: Text('确定删除「${widget.reminder!.title}」吗？'),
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
        ) ??
        false;
    if (!confirmed || !mounted) return;
    try {
      await context.read<ReminderProvider>().delete(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已删除提醒')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('删除失败：$e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.reminder == null ? '新建提醒' : '编辑提醒'),
        actions: [
          if (widget.reminder != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: '删除提醒',
              onPressed: _deleteCurrent,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. 提醒内容
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: '要提醒的事',
              hintText: '例如：交周报',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 24),

          // 2. 快捷时间档位
          const Text('快捷时间', style: TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: List.generate(_quickOptions.length, (i) {
              return ChoiceChip(
                label: Text(_quickOptions[i].$1),
                selected: _selectedQuickIndex == i,
                onSelected: (_) => _pickQuick(i, _quickOptions[i].$2),
              );
            }),
          ),
          const SizedBox(height: 12),

          // 3. 自定义时长（数字 + 单位）
          Row(
            children: [
              const Text('自定义时长'),
              const SizedBox(width: 12),
              SizedBox(
                width: 72,
                child: TextField(
                  controller: _customMinutesController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: '数字',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {
                    _useCustomDuration = true;
                    _selectedQuickIndex = null;
                  }),
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _durationUnit,
                onChanged: (v) => setState(() {
                  _durationUnit = v ?? '分钟';
                  if (_customMinutesController.text.isNotEmpty) {
                    _useCustomDuration = true;
                    _selectedQuickIndex = null;
                  }
                }),
                items: _durationUnits
                    .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                    .toList(),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 4. 自定义日期时间
          OutlinedButton.icon(
            icon: const Icon(Icons.calendar_today),
            label: Text('指定日期时间：${_formatFull(_triggerTime)}'),
            onPressed: _pickDateTime,
          ),
          const SizedBox(height: 24),

          // 5. 重复设置（可选）
          const Text('重复（可选）', style: TextStyle(fontWeight: FontWeight.w500)),
          DropdownButton<String>(
            value: _repeatRule,
            onChanged: (v) => setState(() => _repeatRule = v ?? 'none'),
            items: const [
              DropdownMenuItem(value: 'none', child: Text('不重复')),
              DropdownMenuItem(value: 'daily', child: Text('每天')),
              DropdownMenuItem(value: 'weekly', child: Text('每周')),
              DropdownMenuItem(value: 'custom', child: Text('自定义周几')),
            ],
          ),
          if (_repeatRule == 'custom') _weekdayPicker(),
          const SizedBox(height: 24),

          // 6. 提醒方式（多选，至少一个）
          const Text('提醒方式（可多选）',
              style: TextStyle(fontWeight: FontWeight.w500)),
          CheckboxListTile(
            title: const Text('前台横幅弹窗'),
            value: _popup,
            onChanged: (v) => setState(() => _popup = v ?? false),
          ),
          CheckboxListTile(
            title: const Text('后台系统通知'),
            value: _notification,
            onChanged: (v) => setState(() => _notification = v ?? false),
          ),
          CheckboxListTile(
            title: const Text('全屏弹窗'),
            subtitle: const Text('像来电一样盖住当前页面，关闭 App 也能弹出'),
            value: _fullScreen,
            onChanged: (v) => setState(() {
              _fullScreen = v ?? false;
              if (_fullScreen) _notification = true;
            }),
          ),
          const SizedBox(height: 24),

          FilledButton(
            onPressed: _save,
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Text('保存'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _weekdayPicker() {
    const labels = ['一', '二', '三', '四', '五', '六', '日'];
    return Wrap(
      spacing: 6,
      children: List.generate(7, (i) {
        return FilterChip(
          label: Text(labels[i]),
          selected: _customWeekdays.contains(i),
          onSelected: (selected) {
            setState(() {
              if (selected) {
                _customWeekdays.add(i);
              } else {
                _customWeekdays.remove(i);
              }
            });
          },
        );
      }),
    );
  }

  String _formatFull(DateTime t) {
    return '${t.month}月${t.day}日 ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }
}
