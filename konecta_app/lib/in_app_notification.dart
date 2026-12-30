import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

OverlayEntry? _activeChatBannerEntry;
Timer? _activeChatBannerTimer;

void dismissInAppChatNotification() {
  _activeChatBannerTimer?.cancel();
  _activeChatBannerTimer = null;
  _activeChatBannerEntry?.remove();
  _activeChatBannerEntry = null;
}

/// Displays a sleek top slide-down in-app notification card with haptic & sound
/// feedback whenever a new ride chat message arrives while chat is closed.
void showInAppChatNotification({
  required BuildContext context,
  required String senderName,
  required String messageText,
  required VoidCallback onTapReply,
  Uint8List? avatarBytes,
}) {
  if (!context.mounted) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  dismissInAppChatNotification();

  HapticFeedback.mediumImpact().catchError((_) {});
  SystemSound.play(SystemSoundType.alert).catchError((_) {});

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) => _TopChatBannerWidget(
      senderName: senderName,
      messageText: messageText,
      avatarBytes: avatarBytes,
      onClose: dismissInAppChatNotification,
      onReply: () {
        dismissInAppChatNotification();
        onTapReply();
      },
    ),
  );

  _activeChatBannerEntry = entry;
  overlay.insert(entry);

  _activeChatBannerTimer = Timer(const Duration(seconds: 5), () {
    if (_activeChatBannerEntry == entry) {
      dismissInAppChatNotification();
    }
  });
}

class _TopChatBannerWidget extends StatefulWidget {
  const _TopChatBannerWidget({
    required this.senderName,
    required this.messageText,
    required this.onClose,
    required this.onReply,
    this.avatarBytes,
  });

  final String senderName;
  final String messageText;
  final Uint8List? avatarBytes;
  final VoidCallback onClose;
  final VoidCallback onReply;

  @override
  State<_TopChatBannerWidget> createState() => _TopChatBannerWidgetState();
}

class _TopChatBannerWidgetState extends State<_TopChatBannerWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  )..forward();

  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, -1.1),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 12,
      right: 12,
      child: SafeArea(
        bottom: false,
        child: SlideTransition(
          position: _slide,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Material(
              elevation: 10,
              shadowColor: Colors.black38,
              color: const Color(0xFF083D2A),
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: widget.onReply,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFF0F6E4C),
                        backgroundImage: widget.avatarBytes != null
                            ? MemoryImage(widget.avatarBytes!)
                            : null,
                        child: widget.avatarBytes == null
                            ? const Icon(
                                Icons.mark_chat_unread_rounded,
                                color: Colors.white,
                                size: 20,
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Message from ${widget.senderName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.messageText,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFD6EFE4),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF083D2A),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: widget.onReply,
                        child: const Text(
                          'Reply',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white70,
                          size: 18,
                        ),
                        onPressed: widget.onClose,
                        tooltip: 'Dismiss',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
