import 'package:flutter/material.dart';

import '../models/chat_preview.dart';
import '../theme/colors.dart';
import 'lostly_avatar.dart';

/// Jedan razgovor u listi poruka.
class LostlyChatCard extends StatelessWidget {
  const LostlyChatCard({super.key, required this.chat, required this.onTap});

  final ChatPreview chat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    leading: LostlyAvatar(name: chat.name),
    title: Row(
      children: [
        Expanded(
          child: Text(
            chat.name,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        Text(chat.time, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.circle,
              size: 9,
              color: chat.isFound ? LostlyColors.found : LostlyColors.lost,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(chat.itemTitle, overflow: TextOverflow.ellipsis),
            ),
            if (chat.status != null) _StatusLabel(status: chat.status!),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                chat.lastMessage,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: chat.unread > 0
                    ? const TextStyle(fontWeight: FontWeight.w700)
                    : null,
              ),
            ),
            if (chat.unread > 0)
              Badge(
                label: Text('${chat.unread}'),
                backgroundColor: LostlyColors.graphite,
              ),
          ],
        ),
      ],
    ),
  );
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.status});

  final PickupStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      PickupStatus.pending => ('Zahtjev na čekanju', LostlyColors.signalSoft),
      PickupStatus.returned => ('Vraćeno', LostlyColors.foundSoft),
      PickupStatus.rejected => ('Odbijeno', LostlyColors.lostSoft),
    };
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}
