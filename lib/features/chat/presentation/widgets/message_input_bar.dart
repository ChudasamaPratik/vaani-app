import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../services/socket_service.dart';

class MessageInputBar extends ConsumerStatefulWidget {
  final String conversationId;
  final void Function(String text) onSend;

  const MessageInputBar({
    super.key,
    required this.conversationId,
    required this.onSend,
  });

  @override
  ConsumerState<MessageInputBar> createState() =>
      _MessageInputBarState();
}

class _MessageInputBarState
    extends ConsumerState<MessageInputBar> {
  final _controller = TextEditingController();
  bool _hasText = false;
  Timer? _typingTimer;

  @override
  void dispose() {
    _controller.dispose();
    _typingTimer?.cancel();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() => _hasText = value.trim().isNotEmpty);
    ref
        .read(socketServiceProvider)
        .startTyping(widget.conversationId);
    _typingTimer?.cancel();
    _typingTimer =
        Timer(const Duration(milliseconds: 1500), () {
          ref
              .read(socketServiceProvider)
              .stopTyping(widget.conversationId);
        });
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    setState(() => _hasText = false);
    _typingTimer?.cancel();
    ref
        .read(socketServiceProvider)
        .stopTyping(widget.conversationId);
    widget.onSend(text);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: AppColors.appBg,
        border: Border(
          top: BorderSide(
              color: AppColors.inputBorder, width: 0.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                onChanged: _onChanged,
                onSubmitted: (_) => _send(),
                textCapitalization:
                TextCapitalization.sentences,
                maxLines: 4,
                minLines: 1,
                decoration: InputDecoration(
                  hintText: 'Message...',
                  hintStyle: const TextStyle(
                    color: AppColors.textMuted,
                    fontFamily: 'Nunito',
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                  const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: const BorderSide(
                        color: AppColors.inputBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: const BorderSide(
                        color: AppColors.inputBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: const BorderSide(
                        color: AppColors.sentBubble,
                        width: 1.5),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _hasText ? _send : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _hasText
                      ? AppColors.sentBubble
                      : AppColors.inputBorder,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}