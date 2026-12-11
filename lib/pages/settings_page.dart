import 'package:flutter/material.dart';

import '../services/notification_service.dart';
import '../utils/settings_store.dart';
import 'about_page.dart';

/// 设置页：弹窗位置、按钮文案、延后时长、通知权限引导
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _store = SettingsStore();

  String _position = 'top';
  bool _exactAlarmOk = true;
  bool? _fullScreenOk; // null = 系统版本较低，不需要该权限
  bool _longPressHaptic = true; // 长按多选时的震动反馈
  bool _globalVibration = true; // 提醒振动的全局总开关

  final _button1Controller = TextEditingController();
  final _button2Controller = TextEditingController();
  final _snoozeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final position = await _store.getBannerPosition();
    final b1 = await _store.getButton1Text();
    final b2 = await _store.getButton2Text();
    final snooze = await _store.getSnoozeMinutes();
    final haptic = await _store.getLongPressHaptic();
    final vibration = await _store.getGlobalVibration();
    final alarm = await NotificationService().requestExactAlarmPermission();
    final fullScreen = await NotificationService().canUseFullScreenIntent();
    setState(() {
      _position = position;
      _exactAlarmOk = alarm;
      _fullScreenOk = fullScreen;
      _longPressHaptic = haptic;
      _globalVibration = vibration;
      _button1Controller.text = b1;
      _button2Controller.text = b2;
      _snoozeController.text = snooze.toString();
    });
  }

  @override
  void dispose() {
    _button1Controller.dispose();
    _button2Controller.dispose();
    _snoozeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('横幅位置', style: TextStyle(fontWeight: FontWeight.w500)),
          ListTile(
            title: const Text('顶端'),
            leading: Radio<String>(
              value: 'top',
              groupValue: _position,
              onChanged: (v) async {
                if (v == null) return;
                await _store.setBannerPosition(v);
                setState(() => _position = v);
              },
            ),
          ),
          ListTile(
            title: const Text('底端'),
            leading: Radio<String>(
              value: 'bottom',
              groupValue: _position,
              onChanged: (v) async {
                if (v == null) return;
                await _store.setBannerPosition(v);
                setState(() => _position = v);
              },
            ),
          ),
          const Divider(),

          const Text('按钮文案', style: TextStyle(fontWeight: FontWeight.w500)),
          TextField(
            controller: _button1Controller,
            decoration: const InputDecoration(labelText: '第一个按钮（默认：收到）'),
            onSubmitted: (v) => _saveButton1(v),
          ),
          TextField(
            controller: _button2Controller,
            decoration:
                const InputDecoration(labelText: '第二个按钮（默认：稍后提醒我）'),
            onSubmitted: (v) => _saveButton2(v),
          ),
          TextButton(
            onPressed: () {
              _saveButton1(_button1Controller.text);
              _saveButton2(_button2Controller.text);
            },
            child: const Text('保存按钮文案'),
          ),
          const Divider(),

          const Text('稍后提醒延后时长（分钟）',
              style: TextStyle(fontWeight: FontWeight.w500)),
          TextField(
            controller: _snoozeController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: '默认 5'),
            onSubmitted: (v) => _saveSnooze(v),
          ),
          TextButton(
            onPressed: () => _saveSnooze(_snoozeController.text),
            child: const Text('保存延后时长'),
          ),
          const Divider(),

          SwitchListTile(
            title: const Text('提醒振动'),
            subtitle: const Text('全局总开关：关闭后所有提醒一律不震动'),
            value: _globalVibration,
            onChanged: (v) async {
              await _store.setGlobalVibration(v);
              if (mounted) setState(() => _globalVibration = v);
            },
          ),
          const Divider(),

          SwitchListTile(
            title: const Text('长按震动反馈'),
            subtitle: const Text('长按卡片 2 秒进入多选时，震动一下提示'),
            value: _longPressHaptic,
            onChanged: (v) async {
              await _store.setLongPressHaptic(v);
              if (mounted) setState(() => _longPressHaptic = v);
            },
          ),
          const Divider(),

          ListTile(
            leading: Icon(
              _exactAlarmOk ? Icons.check_circle : Icons.warning,
              color: _exactAlarmOk ? Colors.green : Colors.orange,
            ),
            title: const Text('精确提醒权限'),
            subtitle: Text(_exactAlarmOk
                ? '已开启，提醒会准时响'
                : '未开启，提醒可能延迟几分钟，点此去设置'),
            onTap: _exactAlarmOk ? null : _openAlarmSettings,
          ),
          if (_fullScreenOk != null)
            ListTile(
              leading: Icon(
                _fullScreenOk! ? Icons.check_circle : Icons.warning,
                color: _fullScreenOk! ? Colors.green : Colors.orange,
              ),
              title: const Text('全屏通知权限'),
              subtitle: Text(_fullScreenOk!
                  ? '已开启，全屏提醒可盖住锁屏和当前页面'
                  : '未开启，全屏提醒无法弹出，点此去设置'),
              onTap: _fullScreenOk! ? null : _openFullScreenSettings,
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('关于提醒便签'),
            subtitle: const Text('版本、隐私说明、使用技巧与开源致谢'),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AboutPage()),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveButton1(String v) async {
    final text = v.trim();
    if (text.isEmpty) return;
    await _store.setButton1Text(text);
  }

  Future<void> _saveButton2(String v) async {
    final text = v.trim();
    if (text.isEmpty) return;
    await _store.setButton2Text(text);
  }

  Future<void> _saveSnooze(String v) async {
    final minutes = int.tryParse(v.trim()) ?? 5;
    await _store.setSnoozeMinutes(minutes);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已保存')),
      );
    }
  }

  /// 安卓 12+ 跳转精确闹钟设置页（原生 MethodChannel 实现）
  void _openAlarmSettings() async {
    await NotificationService().openExactAlarmSettings();
    // 返回 App 后刷新权限状态
    final ok = await NotificationService().requestExactAlarmPermission();
    if (mounted) {
      setState(() => _exactAlarmOk = ok);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? '精确闹钟权限已开启' : '请在系统设置中开启「精确闹钟」权限'),
        ),
      );
    }
  }

  /// 安卓 14+ 跳转全屏通知授权页（原生 MethodChannel 实现）
  void _openFullScreenSettings() async {
    await NotificationService().openFullScreenIntentSettings();
    final ok = await NotificationService().canUseFullScreenIntent();
    if (mounted) {
      setState(() => _fullScreenOk = ok);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok == true
              ? '全屏通知权限已开启'
              : '请在系统设置中开启本应用的「全屏通知」权限'),
        ),
      );
    }
  }
}
