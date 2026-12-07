/// Status zahtjeva za preuzimanje prikazan uz razgovor.
enum PickupStatus { pending, returned, rejected }

class ChatPreview {
  const ChatPreview({
    required this.name,
    required this.itemTitle,
    required this.isFound,
    required this.lastMessage,
    required this.time,
    this.status,
    this.unread = 0,
  });

  final String name;
  final String itemTitle;
  final bool isFound;
  final String lastMessage;
  final String time;
  final PickupStatus? status;
  final int unread;
}
