/// 应用基础信息：版本号、名称、反馈邮箱
///
/// 注意：version 需与 pubspec.yaml 中的 version 保持一致，
/// 升级版本时两边都要改，否则更新弹窗不会触发。
class AppInfo {
  AppInfo._();

  /// 应用名称
  static const String appName = '提醒便签';

  /// 版本号（与 pubspec.yaml 同步）
  static const String version = '0.0.1';

  /// 问题反馈邮箱
  static const String feedbackEmail = '3473044495@qq.com';

  /// 更新说明文档（打包进 assets，你自己编辑这个文件即可改弹窗内容）
  ///
  /// 位置：reminder_app/assets/release_notes.md
  /// 规则：每行一条；以 "- " 或 "· " 开头的行会显示成项目符号。
  static const String releaseNotesAsset = 'assets/release_notes.md';
}
