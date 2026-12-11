import 'package:shared_preferences/shared_preferences.dart';

/// 用户偏好设置：弹窗位置、按钮文案、稍后提醒延后时长
/// 用键值存储就够了，不需要数据库
class SettingsStore {
  static const _keyPosition = 'banner_position'; // 'top' 或 'bottom'
  static const _keyButton1 = 'button1_text'; // 第一个按钮（收到）
  static const _keyButton2 = 'button2_text'; // 第二个按钮（稍后提醒我）
  static const _keySnooze = 'snooze_minutes'; // 稍后提醒延后分钟数
  static const _keyLongPressHaptic = 'long_press_haptic'; // 长按多选时是否震动反馈
  static const _keyGlobalVibration = 'global_vibration'; // 全局振动总开关
  static const _keyLastShownVersion = 'last_shown_version'; // 上次展示更新弹窗的版本号

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<String> getBannerPosition() async =>
      (await _prefs).getString(_keyPosition) ?? 'top';

  Future<void> setBannerPosition(String value) async =>
      (await _prefs).setString(_keyPosition, value);

  Future<String> getButton1Text() async =>
      (await _prefs).getString(_keyButton1) ?? '收到';

  Future<void> setButton1Text(String value) async =>
      (await _prefs).setString(_keyButton1, value);

  Future<String> getButton2Text() async =>
      (await _prefs).getString(_keyButton2) ?? '稍后提醒我';

  Future<void> setButton2Text(String value) async =>
      (await _prefs).setString(_keyButton2, value);

  Future<int> getSnoozeMinutes() async =>
      (await _prefs).getInt(_keySnooze) ?? 5;

  Future<void> setSnoozeMinutes(int value) async =>
      (await _prefs).setInt(_keySnooze, value);

  /// 长按多选时是否震动反馈（默认开启）
  Future<bool> getLongPressHaptic() async =>
      (await _prefs).getBool(_keyLongPressHaptic) ?? true;

  Future<void> setLongPressHaptic(bool value) async =>
      (await _prefs).setBool(_keyLongPressHaptic, value);

  /// 全局振动总开关（默认开启）。关闭后所有提醒一律不震动。
  Future<bool> getGlobalVibration() async =>
      (await _prefs).getBool(_keyGlobalVibration) ?? true;

  Future<void> setGlobalVibration(bool value) async =>
      (await _prefs).setBool(_keyGlobalVibration, value);

  /// 上一次展示过更新弹窗的版本号（空 = 从未展示过，即首次运行）
  Future<String> getLastShownVersion() async =>
      (await _prefs).getString(_keyLastShownVersion) ?? '';

  Future<void> setLastShownVersion(String value) async =>
      (await _prefs).setString(_keyLastShownVersion, value);
}
