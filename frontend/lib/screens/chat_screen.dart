import 'dart:async';

import 'package:flutter/material.dart';

import '../components/lostly_avatar.dart';
import '../components/lostly_message_bubble.dart';
import '../models/chat_message.dart';
import '../models/chat_preview.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.chat, required this.apiService});

  final ChatPreview chat;
  final LostlyApiService apiService;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  var _messages = <ChatMessage>[];
  var _isSending = false;
  late final Timer _timer;

  // Nove poruke se provjeravaju svake 3 sekunde.
  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _load());
  }

  @override
  void dispose() {
    _timer.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final messages = await widget.apiService.getMessages(widget.chat.id);
      if (mounted) setState(() => _messages = messages);
    } on LostlyApiException {
      // Sljedeća provjera pokušava ponovo.
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSending) return;
    setState(() => _isSending = true);
    try {
      await widget.apiService.sendMessage(widget.chat.id, text);
      _controller.clear();
      await _load();
    } on LostlyApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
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
