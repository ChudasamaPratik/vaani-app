import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/models/message_model.dart';

class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMine;
  final VoidCallback? onLongPress;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onLongPress,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: 4,
          left:  isMine ? 64 : 0,
          right: isMine ? 0  : 64,
        ),
        child: Align(
          alignment: isMine
              ? Alignment.centerRight
              : Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isMine
                  ? AppColors.sentBubble
                  : AppColors.recvBubble,
              borderRadius: BorderRadius.only(
                topLeft:     const Radius.circular(16),
                topRight:    const Radius.circular(16),
                bottomLeft:  isMine
                    ? const Radius.circular(16)
                    : const Radius.circular(4),
                bottomRight: isMine
                    ? const Radius.circular(4)
                    : const Radius.circular(16),
              ),
              border: isMine
                  ? null
                  : Border.all(
                color: AppColors.inputBorder,
                width: 0.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Content
                if (message.isDeleted)
                  Text(
                    'This message was deleted',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 14,
                      fontStyle: FontStyle.italic,
                      color: isMine
                          ? Colors.white70
                          : AppColors.textMuted,
                    ),
                  )
                else
                  Text(
                    message.text ?? '',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 14,
                      color: isMine
                          ? Colors.white
                          : AppColors.textPrimary,
                    ),
                  ),

                const SizedBox(height: 4),

                // Time + tick
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      DateFormat.jm().format(message.createdAt),
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 10,
                        color: isMine
                            ? Colors.white70
                            : AppColors.textMuted,
                      ),
                    ),
                    if (isMine) ...[
                      const SizedBox(width: 4),
                      _StatusTick(status: message.status),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusTick extends StatelessWidget {
  final String status;
  const _StatusTick({required this.status});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case 'sending':
        return const Icon(Icons.access_time,
            size: 12, color: Colors.white70);
      case 'sent':
        return const Icon(Icons.check,
            size: 14, color: Colors.white70);
      case 'delivered':
        return const Icon(Icons.done_all,
            size: 14, color: Colors.white70);
      case 'read':
        return const Icon(Icons.done_all,
            size: 14, color: AppColors.sentBubble);
      default:
        return const SizedBox.shrink();
    }
  }
}