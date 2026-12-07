class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.text,
    required this.isMine,
    required this.sentAt,
  });

  final String id;
  final String text;
  final bool isMine;
  final DateTime sentAt;

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: json['id'] as String,
    text: json['text'] as String,
    isMine: json['isMine'] as bool,
    sentAt: DateTime.parse(json['sentAt'] as String).toLocal(),
  );
}
