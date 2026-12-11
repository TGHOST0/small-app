import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../utils/app_info.dart';
import '../utils/settings_store.dart';

/// 版本更新弹窗
///
/// - 显示时机：应用打开后，若"上次展示过的版本"与当前版本不一致就弹
///   （首次运行时没有记录 = 视为需要展示；升级版本后版本号变化 = 需要展示）
/// - 内容来源：assets/release_notes.md（自己改这个文件，弹窗内容随之变化）
/// - 关闭方式：右下角「我知道了」
class UpdateNoticeDialog extends StatefulWidget {
  const UpdateNoticeDialog({super.key});

  /// 判断本次是否需要展示更新弹窗（首次运行 / 版本号变化时为 true）
  static Future<bool> shouldShow(SettingsStore store) async {
    final last = await store.getLastShownVersion();
    return last != AppInfo.version;
  }

  @override
  State<UpdateNoticeDialog> createState() => _UpdateNoticeDialogState();
}

class _UpdateNoticeDialogState extends State<UpdateNoticeDialog> {
  late final Future<String> _notes = _loadNotes();

  /// 读取更新说明文档
  Future<String> _loadNotes() async {
    try {
      return await rootBundle.loadString(AppInfo.releaseNotesAsset);
    } catch (_) {
      return '';
    }
  }

  /// 确认已读：记录当前版本，下次打开不再弹
  Future<void> _acknowledge() async {
    await SettingsStore().setLastShownVersion(AppInfo.version);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360, maxHeight: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 头部：图标 + 标题 + 版本号
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.new_releases_outlined,
                        color: Colors.blue, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '版本更新',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w500),
                        ),
                        Text(
                          '当前版本 v${AppInfo.version}',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // 内容区：来自 release_notes.md
            Flexible(
              child: FutureBuilder<String>(
                future: _notes,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  return _buildContent(snap.data ?? '');
                },
              ),
            ),
            const Divider(height: 1),
            // 右下角「我知道了」
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 12, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _acknowledge,
                    child: const Text('我知道了'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 解析文档内容：
  /// 第一行当标题，其余行里以 "- " 或 "· " 开头的渲染成项目符号
  Widget _buildContent(String raw) {
    final lines = raw
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (lines.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text('暂无更新内容。',
            style: TextStyle(fontSize: 13, color: Colors.grey)),
      );
    }

    final title = lines.first;
    final items = lines.skip(1).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 10),
        ...items.map((line) {
          final isBullet =
              line.startsWith('- ') || line.startsWith('· ');
          final text = isBullet ? line.substring(2).trim() : line;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isBullet)
                  const Padding(
                    padding: EdgeInsets.only(top: 6, right: 8),
                    child: SizedBox(
                      width: 4,
                      height: 4,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.grey,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: Text(
                    text,
                    style: const TextStyle(fontSize: 13, height: 1.5),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
