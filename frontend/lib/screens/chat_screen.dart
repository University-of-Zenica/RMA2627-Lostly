import 'package:flutter/material.dart';

import '../components/lostly_avatar.dart';
import '../components/lostly_message_bubble.dart';
import '../models/chat_message.dart';
import '../models/chat_preview.dart';
import '../theme/colors.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.chat});

  final ChatPreview chat;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  late final _messages = [
    ChatMessage(
      text: widget.chat.lastMessage,
      isMine: false,
      sentAt: DateTime.now(),
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(
      () => _messages.add(
        ChatMessage(text: text, isMine: true, sentAt: DateTime.now()),
      ),
    );
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      titleSpacing: 0,
      title: Row(
        children: [
          LostlyAvatar(name: widget.chat.name),
          const SizedBox(width: 12),
          Text(widget.chat.name, style: const TextStyle(fontSize: 18)),
        ],
      ),
    ),
    body: SafeArea(
      child: Column(
        children: [
          ListTile(
            tileColor: LostlyColors.white,
            leading: Icon(
              Icons.circle,
              size: 12,
              color: widget.chat.isFound
                  ? LostlyColors.found
                  : LostlyColors.lost,
            ),
            title: Text(widget.chat.itemTitle),
            subtitle: Text(widget.chat.isFound ? 'PRONAĐENO' : 'IZGUBLJENO'),
          ),
          Expanded(
            child: ListView(
              reverse: true,
              padding: const EdgeInsets.all(16),
              children: [
                for (final message in _messages.reversed)
                  LostlyMessageBubble(message: message),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(
                      hintText: 'Napišite poruku',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Pošalji',
                  onPressed: _send,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
