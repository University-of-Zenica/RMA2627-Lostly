class CommunitySummary {
  const CommunitySummary({
    required this.id,
    required this.code,
    required this.name,
    required this.category,
    required this.visibility,
    this.memberCount = 0,
    this.activeItemCount = 0,
    this.matchCount = 0,
    this.adminName,
    this.membershipRole,
    this.activeEvent,
  });

  final String id;
  final String code;
  final String name;
  final String category;
  final String visibility;
  final int memberCount;
  final int activeItemCount;
  final int matchCount;
  final String? adminName;
  final String? membershipRole;
  final CommunityEvent? activeEvent;

  bool get isPrivate => visibility == 'private';

  factory CommunitySummary.fromJson(Map<String, dynamic> json) =>
      CommunitySummary(
        id: json['id'] as String,
        code: json['code'] as String,
        name: json['name'] as String,
        category: json['category'] as String,
        visibility: json['visibility'] as String,
        memberCount: json['memberCount'] as int? ?? 0,
        activeItemCount: json['activeItemCount'] as int? ?? 0,
        matchCount: json['matchCount'] as int? ?? 0,
        adminName: json['adminName'] as String?,
        membershipRole: json['membershipRole'] as String?,
        activeEvent: json['activeEvent'] is Map<String, dynamic>
            ? CommunityEvent.fromJson(
                json['activeEvent'] as Map<String, dynamic>,
              )
            : null,
      );
}

class CommunityEventItem {
  const CommunityEventItem({
    required this.id,
    required this.title,
    required this.type,
    required this.latitude,
    required this.longitude,
    this.location,
  });

  final String id;
  final String title;
  final String type;
  final double latitude;
  final double longitude;
  final String? location;

  factory CommunityEventItem.fromJson(Map<String, dynamic> json) =>
      CommunityEventItem(
        id: json['id'] as String,
        title: json['title'] as String,
        type: json['type'] as String,
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        location: json['location'] as String?,
      );
}

class CommunityEvent {
  const CommunityEvent({
    required this.id,
    required this.title,
    required this.startsAt,
    required this.endsAt,
    this.communityId,
    this.locationText,
    this.latitude,
    this.longitude,
    this.radiusMeters = 400,
    this.lostCount = 0,
    this.foundCount = 0,
    this.matchCount = 0,
    this.items = const [],
  });

  final String id;
  final String? communityId;
  final String title;
  final String? locationText;
  final double? latitude;
  final double? longitude;
  final int radiusMeters;
  final DateTime startsAt;
  final DateTime endsAt;
  final int lostCount;
  final int foundCount;
  final int matchCount;
  final List<CommunityEventItem> items;

  factory CommunityEvent.fromJson(Map<String, dynamic> json) => CommunityEvent(
    id: json['id'] as String,
    communityId: json['communityId'] as String?,
    title: json['title'] as String,
    locationText: json['locationText'] as String?,
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    radiusMeters: json['radiusMeters'] as int? ?? 400,
    startsAt: DateTime.parse(json['startsAt'] as String),
    endsAt: DateTime.parse(json['endsAt'] as String),
    lostCount: json['lostCount'] as int? ?? 0,
    foundCount: json['foundCount'] as int? ?? 0,
    matchCount: json['matchCount'] as int? ?? 0,
    items: [
      for (final item in json['items'] as List? ?? const [])
        CommunityEventItem.fromJson(item as Map<String, dynamic>),
    ],
  );
}

class CommunityMember {
  const CommunityMember({
    required this.id,
    required this.name,
    required this.role,
    this.avatarUrl,
    this.joinedAt,
  });

  final String id;
  final String name;
  final String role;
  final String? avatarUrl;
  final DateTime? joinedAt;

  factory CommunityMember.fromJson(Map<String, dynamic> json) =>
      CommunityMember(
        id: json['id'] as String,
        name: json['name'] as String,
        role: json['role'] as String,
        avatarUrl: json['avatarUrl'] as String?,
        joinedAt: (json['joinedAt'] as String?) == null
            ? null
            : DateTime.parse(json['joinedAt'] as String),
      );
}

class CommunityItem {
  const CommunityItem({
    required this.id,
    required this.title,
    required this.type,
    required this.status,
    required this.category,
    required this.createdAt,
    this.location,
    this.communityEventId,
    this.photoUrl,
  });

  final String id;
  final String title;
  final String type;
  final String status;
  final String category;
  final DateTime createdAt;
  final String? location;
  final String? communityEventId;
  final String? photoUrl;

  factory CommunityItem.fromJson(Map<String, dynamic> json) => CommunityItem(
    id: json['id'] as String,
    title: json['title'] as String,
    type: json['type'] as String,
    status: json['status'] as String,
    category: json['category'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    location: json['location'] as String?,
    communityEventId: json['communityEventId'] as String?,
    photoUrl: json['photoUrl'] as String?,
  );
}

class CommunityMatch {
  const CommunityMatch({
    required this.id,
    required this.score,
    required this.lostTitle,
    required this.foundTitle,
    required this.createdAt,
  });

  final String id;
  final double? score;
  final String lostTitle;
  final String foundTitle;
  final DateTime createdAt;

  factory CommunityMatch.fromJson(Map<String, dynamic> json) => CommunityMatch(
    id: json['id'] as String,
    score: (json['score'] as num?)?.toDouble(),
    lostTitle: json['lostTitle'] as String,
    foundTitle: json['foundTitle'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

class CommunityDetails {
  const CommunityDetails({
    required this.community,
    required this.members,
    required this.items,
    required this.matches,
    this.invite,
  });

  final CommunitySummary community;
  final List<CommunityMember> members;
  final List<CommunityItem> items;
  final List<CommunityMatch> matches;
  final CommunityInvite? invite;

  factory CommunityDetails.fromJson(Map<String, dynamic> json) =>
      CommunityDetails(
        community: CommunitySummary.fromJson(
          json['community'] as Map<String, dynamic>,
        ),
        members: [
          for (final member in json['members'] as List? ?? const [])
            CommunityMember.fromJson(member as Map<String, dynamic>),
        ],
        items: [
          for (final item in json['items'] as List? ?? const [])
            CommunityItem.fromJson(item as Map<String, dynamic>),
        ],
        matches: [
          for (final match in json['matches'] as List? ?? const [])
            CommunityMatch.fromJson(match as Map<String, dynamic>),
        ],
        invite: json['invite'] is Map<String, dynamic>
            ? CommunityInvite.fromJson(json['invite'] as Map<String, dynamic>)
            : null,
      );
}

class CommunityInvite {
  const CommunityInvite({
    required this.inviteCode,
    required this.slug,
    required this.expiresAt,
  });

  final String inviteCode;
  final String slug;
  final DateTime expiresAt;

  String get url => 'https://lostly.ba/z/$slug';

  factory CommunityInvite.fromJson(Map<String, dynamic> json) =>
      CommunityInvite(
        inviteCode: json['inviteCode'] as String,
        slug: json['slug'] as String,
        expiresAt: DateTime.parse(json['expiresAt'] as String),
      );
}

class CommunityInvitePreview {
  const CommunityInvitePreview({required this.invite, required this.community});

  final CommunityInvite invite;
  final CommunitySummary community;

  factory CommunityInvitePreview.fromJson(Map<String, dynamic> json) =>
      CommunityInvitePreview(
        invite: CommunityInvite.fromJson(json),
        community: CommunitySummary.fromJson(
          json['community'] as Map<String, dynamic>,
        ),
      );
}

class CommunityCreationResult {
  const CommunityCreationResult({required this.details, required this.invite});

  final CommunityDetails details;
  final CommunityInvite invite;

  factory CommunityCreationResult.fromJson(Map<String, dynamic> json) =>
      CommunityCreationResult(
        details: CommunityDetails.fromJson(json),
        invite: CommunityInvite.fromJson(
          json['invite'] as Map<String, dynamic>,
        ),
      );
}
