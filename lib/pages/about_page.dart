import 'package:flutter/material.dart';

import '../utils/app_info.dart';

/// 关于页：应用信息、隐私与数据说明、使用技巧与常见问题、开源致谢与协议
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  /// 应用版本号（与 pubspec.yaml 同步，统一在 AppInfo 里维护）
  static String get appVersion => AppInfo.version;

  /// 问题反馈邮箱
  static String get feedbackEmail => AppInfo.feedbackEmail;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('关于')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _header(),
          const SizedBox(height: 20),
          _privacyCard(),
          const SizedBox(height: 12),
          _tipsCard(),
          const SizedBox(height: 12),
          _legalCard(context),
          const SizedBox(height: 24),
          Center(
            child: Text(
              '© 2026 提醒便签 · v$appVersion',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  /// 顶部：图标 + 名称 + 一句话介绍 + 版本号
  Widget _header() {
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.notifications_active_outlined,
              size: 32, color: Colors.blue),
        ),
        const SizedBox(height: 10),
        const Text(
          '提醒便签',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 4),
        const Text(
          '个人工作提醒 · 简单、准时、不联网',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 2),
        Text(
          '版本 $appVersion',
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }

  /// 隐私与数据：这是用户最关心的一段，放在最前面
  Widget _privacyCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('隐私与数据',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            const Text(
              '你的提醒内容只保存在这台手机上。',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 8),
            ...const [
              '· 不会上传到任何服务器',
              '· 没有账号，也不需要注册登录',
              '· 不发起任何网络请求，不收集个人信息',
              '· 卸载应用时数据会一并清除',
            ].map((e) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(e,
                  style: const TextStyle(
                      fontSize: 13, color: Colors.black87, height: 1.5)),
            )),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                '提示：想立刻清空内容，可在设置页逐条删除提醒；'
                '长按卡片 2 秒还能批量删除。',
                style: TextStyle(fontSize: 12, color: Colors.black87, height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 使用技巧与常见问题：把实测中发现的"用户会困惑的点"写清楚
  Widget _tipsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('使用技巧与常见问题',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            const SizedBox(height: 10),
            _qa('到点没有横幅、也没声音？',
                '检查通知权限与精确闹钟权限。设置页里有「精确提醒权限」，点一下就能直达系统授权页。'),
            _qa('全屏提醒盖不住锁屏？',
                '安卓 14 及以上需要手动开启「全屏通知」权限。'
                '设置页的「全屏通知权限」条目可以直接跳过去。'),
            _qa('屏幕亮着时为什么只弹顶部横幅？',
                '这是安卓的规则：屏幕亮着并且你正在使用手机时，系统不会抢占界面；'
                '灭屏或锁屏时才会全屏弹出。'),
            _qa('重复提醒点「收到」是结束了吗？',
                '不是，是顺延到下一次，提醒会继续有效；单次提醒点「收到」才标记为完成。'),
            _qa('怎么批量删除？',
                '长按卡片满 2 秒会升起多选面板，可以全选、反选后一次删除；'
                '单条删除则是左滑卡片露出「删除」按钮。'),
            _qa('重要的事情能完全靠它吗？',
                '建议重要事项再设一个系统闹钟双保险。系统调度可能受省电、后台限制影响，'
                '偶尔会延迟几分钟。'),
          ],
        ),
      ),
    );
  }

  /// 单条问答
  Widget _qa(String q, String a) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('问：$q',
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w500, height: 1.4)),
          const SizedBox(height: 3),
          Text('答：$a',
              style: const TextStyle(
                  fontSize: 12.5, color: Colors.black87, height: 1.5)),
        ],
      ),
    );
  }

  /// 开源致谢与协议：点击展开各自的详细说明
  Widget _legalCard(BuildContext context) {
    return Card(
      child: Column(
        children: [
          _legalTile(
            context,
            icon: Icons.thumb_up_outlined,
            title: '开源许可与组件致谢',
            onTap: () => _showDialog(
              context,
              title: '开源许可与组件致谢',
              body: '本应用基于 Flutter 框架开发，感谢以下开源项目的贡献：\n\n'
                  '· Flutter / Dart —— Google，BSD-3-Clause\n'
                  '· sqflite —— Tencent，MIT License\n'
                  '· path —— Dart Team，BSD-3-Clause\n'
                  '· shared_preferences —— Flutter Community，BSD-3-Clause\n'
                  '· flutter_local_notifications —— BSD-3-Clause\n'
                  '· flutter_slidable —— MIT License\n'
                  '· timezone —— MIT License\n'
                  '· intl —— BSD-3-Clause\n'
                  '· provider —— MIT License\n\n'
                  '各组件的完整许可文本，请见其项目主页。',
            ),
          ),
          const Divider(height: 1),
          _legalTile(
            context,
            icon: Icons.privacy_tip_outlined,
            title: '隐私政策',
            onTap: () => _showDialog(
              context,
              title: '隐私政策',
              body: '一、我们收集什么\n'
                  '本应用不收集任何个人信息，也不收集你的提醒内容。\n\n'
                  '二、数据存放在哪\n'
                  '你的全部提醒保存在本机应用私有数据库中，不会离开你的手机，'
                  '也不会与任何人共享。\n\n'
                  '三、网络访问\n'
                  '本应用不发起任何网络请求。\n\n'
                  '四、权限用途\n'
                  '· 通知权限：到点提醒你\n'
                  '· 精确闹钟：保证提醒准时触发\n'
                  '· 全屏通知：像来电一样盖住锁屏与当前页面\n'
                  '· 开机自启：手机重启后恢复提醒\n'
                  '· 振动：到点震动提示（可在设置页全局关闭）\n\n'
                  '五、你的控制权\n'
                  '你可以随时在应用内删除任意提醒；卸载应用会删除全部本地数据。',
            ),
          ),
          const Divider(height: 1),
          _legalTile(
            context,
            icon: Icons.mail_outline,
            title: '问题反馈',
            onTap: () => _showDialog(
              context,
              title: '问题反馈',
              body: '遇到问题、想要新功能，或者觉得哪里用着别扭，'
                  '都欢迎直接写信告诉我：\n\n'
                  '$feedbackEmail\n\n'
                  '反馈时请附上：\n'
                  '· 手机型号与系统版本\n'
                  '· 具体的操作步骤\n'
                  '· 问题出现的现象',
            ),
          ),
          const Divider(height: 1),
          _legalTile(
            context,
            icon: Icons.history,
            title: '更新日志',
            onTap: () => _showDialog(
              context,
              title: '更新日志',
              body: 'v$appVersion（当前版本）\n\n'
                  '· 振动改为全局开关，设置里一键控制\n'
                  '· 新增关于页面：隐私说明、使用技巧、开源致谢\n'
                  '· 左滑卡片露出删除按钮，长按 2 秒批量管理\n'
                  '· 提醒日期显示与实际触发时间保持一致\n'
                  '· 支持全屏弹窗提醒，像来电一样盖住锁屏',
            ),
          ),
        ],
      ),
    );
  }

  Widget _legalTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, size: 20),
      title: Text(title, style: const TextStyle(fontSize: 14)),
      trailing: const Icon(Icons.chevron_right, size: 18),
      onTap: onTap,
    );
  }

  /// 统一的说明弹窗
  void _showDialog(
    BuildContext context, {
    required String title,
    required String body,
  }) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(body, style: const TextStyle(fontSize: 13, height: 1.6)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }
}
