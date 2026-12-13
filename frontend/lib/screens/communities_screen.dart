import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../app/language.dart';
import '../components/profile_surface.dart';
import '../models/community.dart';
import '../models/lostly_user.dart';
import '../navigation/lostly_navigation.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';
import 'chat_list_screen.dart';
import 'community_create_screen.dart';
import 'community_detail_screen.dart';
import 'community_join_screen.dart';
import 'map_screen.dart';
import 'profile_screen.dart';

class CommunitiesScreen extends StatefulWidget {
  const CommunitiesScreen({super.key, required this.user, required this.api});

  final LostlyUser user;
  final LostlyApiService api;

  @override
  State<CommunitiesScreen> createState() => _CommunitiesScreenState();
}

class _CommunitiesScreenState extends State<CommunitiesScreen> {
  var _discover = false;
  var _loading = true;
  String? _error;
  List<CommunitySummary> _communities = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final communities = _discover
          ? await widget.api.discoverCommunities()
          : await widget.api.getMyCommunities();
      if (!mounted) return;
      setState(() {
        _communities = communities;
        _loading = false;
      });
    } on LostlyApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _openCommunity(CommunitySummary community) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CommunityDetailScreen(
          communityId: community.id,
          api: widget.api,
          user: widget.user,
        ),
      ),
    );
    if (mounted) _load();
  }

  Future<void> _joinPublic(CommunitySummary community) async {
    try {
      await widget.api.joinCommunity(communityId: community.id);
      if (!mounted) return;
      await _load();
      await _openCommunity(community);
    } on LostlyApiException catch (error) {
      if (mounted) _message(error.message);
    }
  }

  Future<void> _openJoin() async {
    final communityId = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => CommunityJoinScreen(api: widget.api),
      ),
    );
    if (!mounted || communityId == null) return;
    await _load();
    try {
      final details = await widget.api.getCommunityDetails(communityId);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => CommunityDetailScreen(
            communityId: communityId,
            api: widget.api,
            user: widget.user,
            initialDetails: details,
          ),
        ),
      );
    } on LostlyApiException catch (error) {
      if (mounted) _message(error.message);
    }
  }

  Future<void> _create() async {
    final result = await Navigator.of(context).push<CommunityCreationResult>(
      MaterialPageRoute<CommunityCreationResult>(
        builder: (_) => CommunityCreateScreen(api: widget.api),
      ),
    );
    if (!mounted || result == null) return;
    await _load();
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CommunityDetailScreen(
          communityId: result.details.community.id,
          api: widget.api,
          user: widget.user,
          initialDetails: result.details,
          createdInvite: result.invite,
        ),
      ),
    );
    if (mounted) _load();
  }

  void _message(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  void _navigate(int index) {
    if (index == 0) {
      Navigator.of(context)
          .popUntil((route) => route.settings.name == '/home' || route.isFirst);
    } else if (index == 1) {
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => MapScreen(api: widget.api, user: widget.user),
        ),
      );
    } else if (index == 3) {
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) =>
              ChatListScreen(user: widget.user, apiService: widget.api),
        ),
      );
    } else if (index == 4) {
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) =>
              ProfileScreen(user: widget.user, apiService: widget.api),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.pageCanvas,
    appBar: AppBar(
      automaticallyImplyLeading: false,
      titleSpacing: 20,
      title: Text(
        context.tr('Zajednice', 'Communities'),
        style: Theme.of(context).textTheme.displaySmall,
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: IconButton.filledTonal(
            tooltip: context.tr(
              'Unesi kod ili skeniraj QR',
              'Enter code or scan QR',
            ),
            onPressed: _openJoin,
            icon: const Icon(Icons.qr_code_2_rounded),
          ),
        ),
      ],
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 14),
          child: _CommunityTabs(
            discover: _discover,
            onChanged: (value) {
              if (_discover == value) return;
              setState(() {
                _discover = value;
                _loading = true;
              });
              _load();
            },
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _load,
                        child: Text(context.tr('Pokušaj ponovo', 'Try again')),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _communities.isEmpty
                      ? ListView(
                          children: [
                            const SizedBox(height: 110),
                            Icon(
                              _discover
                                  ? Icons.explore_outlined
                                  : Icons.groups_outlined,
                              size: 54,
                              color: context.panelMuted,
                            ),
                            const SizedBox(height: 12),
                            Center(
                              child: Text(
                                _discover
                                    ? context.tr(
                                        'Nema novih javnih zajednica.',
                                        'No new public communities.',
                                      )
                                    : context.tr(
                                        'Još niste član nijedne zajednice.',
                                        'You have not joined a community yet.',
                                      ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 100),
                          itemCount: _communities.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final community = _communities[index];
                            return CommunityPassCard(
                              community: community,
                              discover: _discover,
                              onTap: () => _openCommunity(community),
                              onJoin: _discover
                                  ? () => _joinPublic(community)
                                  : null,
                            );
                          },
                        ),
                ),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _create,
      backgroundColor: LostlyColors.signal,
      foregroundColor: LostlyColors.graphite,
      icon: const Icon(Icons.add),
      label: Text(context.tr('Nova zajednica', 'New community')),
    ),
    bottomNavigationBar: LostlyNavigation(
      apiService: widget.api,
      selectedIndex: 2,
      onDestinationSelected: _navigate,
    ),
  );
}

class _CommunityTabs extends StatelessWidget {
  const _CommunityTabs({required this.discover, required this.onChanged});

  final bool discover;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 46,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: context.isDark
          ? Theme.of(context).colorScheme.surfaceContainerHigh
          : const Color(0xFFE2E5E7),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        _tab(context, context.tr('Moje', 'Mine'), false),
        _tab(context, context.tr('Otkrij', 'Discover'), true),
      ],
    ),
  );

  Widget _tab(BuildContext context, String label, bool value) => Expanded(
    child: GestureDetector(
      onTap: () => onChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: discover == value ? context.panelColor : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: discover == value ? profileShadow : null,
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    ),
  );
}

class CommunityPassCard extends StatelessWidget {
  const CommunityPassCard({
    super.key,
    required this.community,
    required this.onTap,
    this.discover = false,
    this.onJoin,
  });

  final CommunitySummary community;
  final VoidCallback onTap;
  final bool discover;
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) => ProfileSurface(
    radius: 18,
    child: InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CommunityIcon(category: community.category, size: 54),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _CommunityTag(
                            icon: _categoryIcon(community.category),
                            label: _categoryName(context, community.category),
                            color: const Color(0xFFDCE7FF),
                            ink: LostlyColors.info,
                          ),
                          _CommunityTag(
                            icon: community.isPrivate
                                ? Icons.lock_outline
                                : Icons.public,
                            label: community.isPrivate
                                ? context.tr('Privatna', 'Private')
                                : context.tr('Javna', 'Public'),
                            color: context.isDark
                                ? Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHigh
                                : const Color(0xFFE8EAEC),
                            ink: context.panelMuted,
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        community.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${community.memberCount} ${context.tr('članova', 'members')}',
                        style: TextStyle(
                          color: context.panelMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                const Icon(Icons.circle, size: 14, color: Color(0xFFECEFF0)),
                Expanded(
                  child: CustomPaint(
                    painter: _DashedDivider(context.panelOutline),
                  ),
                ),
                const Icon(Icons.circle, size: 14, color: Color(0xFFECEFF0)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 14, 12),
            child: Row(
              children: [
                SizedBox(
                  width: 82,
                  height: 20,
                  child: CustomPaint(painter: _BarcodePainter(community.code)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    community.code,
                    style: TextStyle(
                      color: context.panelMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                if (discover)
                  TextButton(
                    onPressed: onJoin,
                    child: Text(context.tr('Pridruži se', 'Join')),
                  )
                else ...[
                  if (community.matchCount > 0)
                    _CommunityTag(
                      icon: Icons.join_inner,
                      label: '${community.matchCount}',
                      color: LostlyColors.signalSoft,
                      ink: LostlyColors.graphite,
                    ),
                  const SizedBox(width: 8),
                  Text(
                    '${community.activeItemCount} ${context.tr('aktivnih', 'active')}',
                    style: TextStyle(color: context.panelMuted, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _CommunityTag extends StatelessWidget {
  const _CommunityTag({
    required this.icon,
    required this.label,
    required this.color,
    required this.ink,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color ink;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: ink),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: ink,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _CommunityIcon extends StatelessWidget {
  const _CommunityIcon({required this.category, this.size = 52});

  final String category;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: switch (category) {
        'school' || 'university' => const Color(0xFFD3DEE5),
        'concert' => const Color(0xFFE0D9EA),
        'travel' => const Color(0xFFDCE5D3),
        _ => const Color(0xFFE7E0D5),
      },
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(
      _categoryIcon(category),
      color: const Color(0xFF536673),
      size: size * .5,
    ),
  );
}

IconData _categoryIcon(String category) => switch (category) {
  'school' => Icons.school_outlined,
  'university' => Icons.account_balance_outlined,
  'concert' => Icons.music_note,
  'travel' => Icons.hiking,
  _ => Icons.category_outlined,
};

String _categoryName(BuildContext context, String category) =>
    switch (category) {
      'school' => context.tr('Škola', 'School'),
      'university' => context.tr('Fakultet', 'University'),
      'concert' => context.tr('Koncert', 'Concert'),
      'travel' => context.tr('Putovanje', 'Travel'),
      _ => context.tr('Ostalo', 'Other'),
    };

class _DashedDivider extends CustomPainter {
  _DashedDivider(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, 0), Offset(x + 3, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedDivider oldDelegate) => oldDelegate.color != color;
}

class _BarcodePainter extends CustomPainter {
  _BarcodePainter(this.value);

  final String value;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF17191B);
    var x = 0.0;
    for (final unit in value.codeUnits) {
      for (var bit = 0; bit < 8; bit++) {
        if (((unit >> bit) & 1) == 1) {
          final width = bit.isEven ? 1.4 : 2.2;
          canvas.drawRect(Rect.fromLTWH(x, 0, width, size.height), paint);
          x += width + 1;
        } else {
          x += 1.4;
        }
        if (x >= size.width) return;
      }
      x += 1;
    }
  }

  @override
  bool shouldRepaint(_BarcodePainter oldDelegate) => oldDelegate.value != value;
}

Future<void> showCommunityInviteSheet(
  BuildContext context, {
  required LostlyApiService api,
  required CommunitySummary community,
  required CommunityInvite invite,
  required bool isAdmin,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: context.panelColor,
  builder: (_) => _CommunityInviteSheet(
    api: api,
    community: community,
    invite: invite,
    isAdmin: isAdmin,
  ),
);

class _CommunityInviteSheet extends StatefulWidget {
  const _CommunityInviteSheet({
    required this.api,
    required this.community,
    required this.invite,
    required this.isAdmin,
  });

  final LostlyApiService api;
  final CommunitySummary community;
  final CommunityInvite invite;
  final bool isAdmin;

  @override
  State<_CommunityInviteSheet> createState() => _CommunityInviteSheetState();
}

class _CommunityInviteSheetState extends State<_CommunityInviteSheet> {
  late CommunityInvite _invite = widget.invite;
  var _busy = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _invite.url));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Link kopiran.', 'Link copied.'))),
      );
    }
  }

  Future<void> _share({String? subject}) async {
    await SharePlus.instance.share(
      ShareParams(
        title: widget.community.name,
        subject: subject,
        text:
            '${widget.community.name}\n${_invite.url}\nKod: ${_invite.inviteCode}',
      ),
    );
  }

  Future<void> _regenerate() async {
    setState(() => _busy = true);
    try {
      final invite = await widget.api.regenerateCommunityInvite(
        widget.community.id,
      );
      if (mounted) setState(() => _invite = invite);
    } on LostlyApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = MaterialLocalizations.of(context)
        .formatShortDate(_invite.expiresAt.toLocal());
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr('Pozovi članove', 'Invite members'),
                    style: const TextStyle(
                      fontFamily: 'Barlow Condensed',
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.isDark
                    ? Theme.of(context).colorScheme.surfaceContainerHigh
                    : const Color(0xFFF4F5F6),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(
                    context.tr('Kod za pridruživanje', 'Join code'),
                    style: TextStyle(
                      color: context.panelMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 4,
                    children: [
                      for (final char in _invite.inviteCode.characters)
                        Container(
                          width: 30,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: LostlyColors.graphite,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            char,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr(
                      'Važi do $date. Možete ga poništiti u svakom trenutku.',
                      'Valid until $date. You can revoke it at any time.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.panelMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.isDark
                          ? Theme.of(context).colorScheme.surfaceContainerHigh
                          : const Color(0xFFF4F5F6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _invite.url.replaceFirst('https://', ''),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _copy,
                  icon: const Icon(Icons.copy, size: 18),
                  label: Text(context.tr('Kopiraj', 'Copy')),
                  style: FilledButton.styleFrom(
                    backgroundColor: LostlyColors.graphite,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _InviteAction(
                  icon: Icons.chat_bubble_outline,
                  label: context.tr('Poruka', 'Message'),
                  onTap: () => _share(),
                ),
                _InviteAction(
                  icon: Icons.mail_outline,
                  label: context.tr('Email', 'Email'),
                  onTap: () => _share(subject: widget.community.name),
                ),
                _InviteAction(
                  icon: Icons.qr_code_2,
                  label: context.tr('QR kod', 'QR code'),
                  onTap: () => _showInviteQr(context, _invite.url),
                ),
                _InviteAction(
                  icon: Icons.more_horiz,
                  label: context.tr('Ostalo', 'More'),
                  onTap: () => _share(),
                ),
              ],
            ),
            if (widget.isAdmin) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _busy ? null : _regenerate,
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                label: Text(
                  context.tr('Napravi novi kod', 'Generate a new code'),
                ),
              ),
            ],
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => _share(),
              style: profileButtonStyle(background: LostlyColors.signal),
              icon: const Icon(Icons.share_outlined),
              label: Text(context.tr('Podijeli link', 'Share link')),
            ),
          ],
        ),
      ),
    );
  }
}

class _InviteAction extends StatelessWidget {
  const _InviteAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            CircleAvatar(
              backgroundColor: context.isDark
                  ? Theme.of(context).colorScheme.surfaceContainerHigh
                  : const Color(0xFFECEFF0),
              foregroundColor: context.panelText,
              child: Icon(icon, size: 20),
            ),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    ),
  );
}

Future<void> _showInviteQr(BuildContext context, String url) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'QR kod za pridruživanje',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              QrImageView(data: url, size: 220),
              const SizedBox(height: 16),
              SelectableText(url),
            ],
          ),
        ),
      ),
    );
