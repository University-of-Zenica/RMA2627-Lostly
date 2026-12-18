/// SQL conditions for whether a user may see a report.
///
/// [report] is the report's table alias, [user] the SQL expression for the
/// viewer's id (for example `$1`).
library;

/// The report's group, joined as [group], is public or has [user] as member.
String groupVisible(String group, String report, String user) =>
    '''(NOT COALESCE($group.is_private, FALSE) OR EXISTS (
      SELECT 1 FROM group_members gm
      WHERE gm.group_id = $report.group_id AND gm.user_id = $user
    ))''';

/// The report's community, joined as [community], is not private or has
/// [user] as member.
String communityVisible(String community, String report, String user) =>
    '''($community.visibility IS DISTINCT FROM 'private' OR EXISTS (
      SELECT 1 FROM community_members cm
      WHERE cm.community_id = $report.community_id AND cm.user_id = $user
    ))''';
