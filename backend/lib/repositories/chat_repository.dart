import 'dart:typed_data';

import 'package:postgres/postgres.dart';

class ChatRepository {
  ChatRepository(this._database);

  final Connection _database;
  static const _communityReportAccess = '''
    NOT EXISTS (
      SELECT 1 FROM item_reports private_report
      JOIN communities private_community
        ON private_community.id = private_report.community_id
      WHERE private_report.report_id IN (
        COALESCE(c.related_item_id, m.found_report_id), m.lost_report_id
      )
        AND private_community.visibility = 'private'
        AND NOT EXISTS (
          SELECT 1 FROM community_members cm
          WHERE cm.community_id = private_report.community_id AND cm.user_id = \$1
        )
    )
  ''';

  /// Razgovori korisnika, najnoviji prvi.
  Future<List<Map<String, Object?>>> conversations(
    String userId, {
    String? conversationId,
  }) async {
    final result = await _database.execute(
      'SELECT c.conversation_id, other.name, item.title, item.type, '
      'last.content, last.sent_at, pickup.status, '
      '(SELECT COUNT(*) FROM messages u '
      'WHERE u.conversation_id = c.conversation_id '
      'AND u.sender_id <> \$1 AND NOT u.is_read)::int '
      'FROM conversations c '
      'JOIN conversation_members me ON me.conversation_id = c.conversation_id '
      'AND me.user_id = \$1 '
      'JOIN conversation_members them '
      'ON them.conversation_id = c.conversation_id AND them.user_id <> \$1 '
      'JOIN users other ON other.user_id = them.user_id '
      'LEFT JOIN matches m ON m.match_id = c.related_match_id '
      'LEFT JOIN item_reports item ON item.report_id = '
      'COALESCE(c.related_item_id, m.found_report_id) '
      'LEFT JOIN pickup_requests pickup ON pickup.match_id = m.match_id '
      'LEFT JOIN LATERAL (SELECT sent_at, '
      'CASE WHEN content = \'\' THEN \'Fotografija\' ELSE content END '
      'AS content FROM messages '
      'WHERE conversation_id = c.conversation_id '
      'ORDER BY sent_at DESC LIMIT 1) last ON TRUE '
      'WHERE (\$2::uuid IS NULL OR c.conversation_id = \$2::uuid) '
      'AND $_communityReportAccess '
      'ORDER BY COALESCE(last.sent_at, c.created_at) DESC',
      parameters: [userId, conversationId],
    );
    return result
        .map(
          (row) => {
            'id': row[0].toString(),
            'name': row[1],
            'itemTitle': row[2] ?? 'Predmet',
            'isFound': row[3]?.toString() == 'FOUND',
            'lastMessage': row[4],
            'lastAt': (row[5] as DateTime?)?.toIso8601String(),
            'pickupStatus': row[6],
            'unread': row[7],
          },
        )
        .toList();
  }

  /// Broj nepročitanih poruka, 0 ako su obavijesti o porukama isključene.
  Future<int> unreadCount(String userId) async {
    final result = await _database.execute(
      'SELECT COUNT(*)::int FROM messages m '
      'JOIN conversation_members c ON c.conversation_id = m.conversation_id '
      'AND c.user_id = \$1 '
      'WHERE m.sender_id <> \$1 AND NOT m.is_read AND NOT EXISTS '
      '(SELECT 1 FROM user_settings s '
      'WHERE s.user_id = \$1 AND NOT s.notify_messages)',
      parameters: [userId],
    );
    return result.first[0]! as int;
  }

  /// Vraća razgovor za poklapanje, a ako ga nema, pravi novi.
  /// `null` ako korisnik nema pravo na to poklapanje.
  Future<String?> openForMatch(String matchId, String userId) =>
      _database.runTx((tx) async {
        // Zaključavanje sprječava da nastanu dva razgovora odjednom.
        final users = await tx.execute(
          'SELECT lost.user_id, found.user_id FROM matches m '
          'JOIN item_reports lost ON lost.report_id = m.lost_report_id '
          'JOIN item_reports found ON found.report_id = m.found_report_id '
          'WHERE m.match_id = \$1 FOR UPDATE OF m',
          parameters: [matchId],
        );
        if (users.isEmpty) return null;
        final members = {users.first[0].toString(), users.first[1].toString()};
        if (members.length != 2 || !members.contains(userId)) return null;
        final visible = await tx.execute(
          '''SELECT 1 FROM matches m
          WHERE m.match_id = \$1 AND NOT EXISTS (
            SELECT 1 FROM item_reports r JOIN communities community
              ON community.id = r.community_id
            WHERE r.report_id IN (m.lost_report_id, m.found_report_id)
              AND community.visibility = 'private'
              AND NOT EXISTS (
                SELECT 1 FROM community_members cm
                WHERE cm.community_id = r.community_id AND cm.user_id = \$2
              )
          )''',
          parameters: [matchId, userId],
        );
        if (visible.isEmpty) return null;

        final existing = await tx.execute(
          'SELECT conversation_id FROM conversations '
          'WHERE related_match_id = \$1',
          parameters: [matchId],
        );
        if (existing.isNotEmpty) return existing.first[0].toString();

        final created = await tx.execute(
          'INSERT INTO conversations (related_match_id) VALUES (\$1) '
          'RETURNING conversation_id',
          parameters: [matchId],
        );
        final id = created.first[0].toString();
        for (final member in members) {
          await tx.execute(
            'INSERT INTO conversation_members (conversation_id, user_id) '
            'VALUES (\$1, \$2)',
            parameters: [id, member],
          );
        }
        return id;
      });

  Future<bool> isMember(String conversationId, String userId) async {
    final result = await _database.execute(
      '''SELECT 1 FROM conversation_members cm
      JOIN conversations c ON c.conversation_id = cm.conversation_id
      LEFT JOIN matches m ON m.match_id = c.related_match_id
      WHERE cm.conversation_id = \$2 AND cm.user_id = \$1
        AND $_communityReportAccess''',
      parameters: [userId, conversationId],
    );
    return result.isNotEmpty;
  }

  /// Poruke razgovora. Tuđe poruke se usput označe kao pročitane.
  Future<List<Map<String, Object?>>> messages(
    String conversationId,
    String userId,
  ) async {
    await _database.execute(
      'UPDATE messages SET is_read = TRUE '
      'WHERE conversation_id = \$1 AND sender_id <> \$2 AND NOT is_read',
      parameters: [conversationId, userId],
    );
    final result = await _database.execute(
      'SELECT message_id, content, sender_id, sent_at, image IS NOT NULL '
      'FROM messages '
      'WHERE conversation_id = \$1 ORDER BY sent_at',
      parameters: [conversationId],
    );
    return result
        .map(
          (row) => {
            'id': row[0].toString(),
            'text': row[1],
            'isMine': row[2].toString() == userId,
            'sentAt': (row[3] as DateTime).toIso8601String(),
            'hasImage': row[4],
          },
        )
        .toList();
  }

  Future<void> send(
    String conversationId,
    String userId,
    String text,
    Uint8List? image,
  ) async {
    await _database.execute(
      'INSERT INTO messages (conversation_id, sender_id, content, image) '
      'VALUES (\$1, \$2, \$3, \$4)',
      parameters: [
        conversationId,
        userId,
        text,
        TypedValue(Type.byteArray, image),
      ],
    );
  }

  /// Slika poruke, samo za učesnike razgovora.
  Future<Uint8List?> image(String messageId, String userId) async {
    final result = await _database.execute(
      'SELECT m.image FROM messages m '
      'JOIN conversation_members c ON c.conversation_id = m.conversation_id '
      'JOIN conversations conversation ON conversation.conversation_id = c.conversation_id '
      'LEFT JOIN matches linked_match ON linked_match.match_id = conversation.related_match_id '
      'WHERE m.message_id = \$1 AND c.user_id = \$2 AND NOT EXISTS ('
      'SELECT 1 FROM item_reports private_report '
      'JOIN communities private_community ON private_community.id = private_report.community_id '
      'WHERE private_report.report_id IN ('
      'COALESCE(conversation.related_item_id, linked_match.found_report_id), linked_match.lost_report_id) '
      'AND private_community.visibility = \'private\' AND NOT EXISTS ('
      'SELECT 1 FROM community_members cm WHERE cm.community_id = private_report.community_id '
      'AND cm.user_id = \$2))',
      parameters: [messageId, userId],
    );
    return result.isEmpty ? null : result.first[0] as Uint8List?;
  }
}
