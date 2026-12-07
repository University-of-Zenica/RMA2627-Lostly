/// Status zahtjeva za preuzimanje prikazan uz razgovor.
enum PickupStatus { pending, returned, rejected }

class ChatPreview {
  const ChatPreview({
    required this.id,
    required this.name,
    required this.itemTitle,
    required this.isFound,
    required this.lastMessage,
    required this.time,
    this.status,
    this.unread = 0,
  });

  final String id;
  final String name;
  final String itemTitle;
  final bool isFound;
  final String lastMessage;
  final String time;
  final PickupStatus? status;
  final int unread;

  factory ChatPreview.fromJson(Map<String, dynamic> json) => ChatPreview(
    id: json['id'] as String,
    name: json['name'] as String,
    itemTitle: json['itemTitle'] as String,
    isFound: json['isFound'] as bool,
    lastMessage: json['lastMessage'] as String? ?? 'Još nema poruka.',
    time: _shortTime(json['lastAt'] as String?),
    status: switch (json['pickupStatus']) {
      'PENDING' => PickupStatus.pending,
      'RETURNED' || 'COMPLETED' => PickupStatus.returned,
      'REJECTED' => PickupStatus.rejected,
      _ => null,
    },
    unread: json['unread'] as int,
  );

  /// Danas prikazuje sat, a starije poruke datum.
  static String _shortTime(String? value) {
    if (value == null) return '';
    final time = DateTime.parse(value).toLocal();
    final now = DateTime.now();
    final isToday =
        time.year == now.year && time.month == now.month && time.day == now.day;
    return isToday
        ? '${time.hour}:${'${time.minute}'.padLeft(2, '0')}'
        : '${time.day}. ${time.month}.';
  }
}
