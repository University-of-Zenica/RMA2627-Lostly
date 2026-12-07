import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../theme/colors.dart';

/// Moje poruke su tamne i desno, tuđe bijele i lijevo.
class LostlyMessageBubble extends StatelessWidget {
  const LostlyMessageBubble({super.key, required this.message, this.image});

  final ChatMessage message;
  final ImageProvider? image;

  @override
  Widget build(BuildContext context) {
    final color = message.isMine ? LostlyColors.white : LostlyColors.graphite;
    return Align(
      alignment: message.isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 290),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: message.isMine ? LostlyColors.graphite : LostlyColors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (image != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image(
                  image: image!,
                  errorBuilder: (_, _, _) =>
                      Icon(Icons.broken_image_outlined, color: color),
                ),
              ),
            if (message.text.isNotEmpty)
              Text(message.text, style: TextStyle(color: color, fontSize: 15)),
            Text(
              TimeOfDay.fromDateTime(message.sentAt).format(context),
              style: TextStyle(color: color.withAlpha(150), fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
