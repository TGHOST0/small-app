import 'package:flutter/material.dart';

import '../models/reminder.dart';
import '../utils/settings_store.dart';

/// 横幅弹窗组件：从屏幕顶端或底端滑入，两个按钮（文案可自定义）
/// 用 Overlay 实现，不打断当前页面，点按钮即消失
class BannerOverlay {
  static OverlayEntry? _current;

  /// 显示横幅。context 用于拿 Overlay，onReceived/onSnooze 是按钮回调
  static Future<void> show({
    required BuildContext context,
    required Reminder reminder,
    required VoidCallback onReceived,
    required VoidCallback onSnooze,
  }) async {
    // 同一时间只显示一个横幅
    _current?.remove();

    final store = SettingsStore();
    final position = await store.getBannerPosition(); // 'top' 或 'bottom'
    final button1 = await store.getButton1Text();
    final button2 = await store.getButton2Text();

    final overlay = Overlay.of(context);
    final entry = OverlayEntry(
      builder: (_) => _BannerWidget(
        reminder: reminder,
        isTop: position == 'top',
        button1Text: button1,
        button2Text: button2,
        onReceived: () {
          dismiss();
          onReceived();
        },
        onSnooze: () {
          dismiss();
          onSnooze();
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }

  static void dismiss() {
    _current?.remove();
    _current = null;
  }
}

class _BannerWidget extends StatefulWidget {
  final Reminder reminder;
  final bool isTop;
  final String button1Text;
  final String button2Text;
  final VoidCallback onReceived;
  final VoidCallback onSnooze;

  const _BannerWidget({
    required this.reminder,
    required this.isTop,
    required this.button1Text,
    required this.button2Text,
    required this.onReceived,
    required this.onSnooze,
  });

  @override
  State<_BannerWidget> createState() => _BannerWidgetState();
}

class _BannerWidgetState extends State<_BannerWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    // 从屏幕外滑入：顶端从上方来，底端从下方来
    final begin = widget.isTop ? const Offset(0, -1) : const Offset(0, 1);
    _slide = Tween<Offset>(begin: begin, end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 顶部留状态栏高度，底部留安全区
    final top = widget.isTop ? MediaQuery.of(context).padding.top + 12 : null;
    final bottom =
        widget.isTop ? null : MediaQuery.of(context).padding.bottom + 12;

    return Positioned(
      left: 12,
      right: 12,
      top: top,
      bottom: bottom,
      child: SlideTransition(
        position: _slide,
        child: SafeArea(
          child: Card(
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.notifications_active, color: Colors.blue),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.reminder.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '该做这件事了',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: widget.onReceived,
                          child: Text(widget.button1Text),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: widget.onSnooze,
                          child: Text(widget.button2Text),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
