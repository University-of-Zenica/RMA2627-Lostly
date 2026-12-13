import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../app/language.dart';
import '../components/profile_surface.dart';
import '../models/community.dart';
import '../models/lostly_user.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';
import 'communities_screen.dart';
import 'report_item_screen.dart';

class CommunityDetailScreen extends StatefulWidget {
  const CommunityDetailScreen({
    super.key,
    required this.communityId,
    required this.api,
    required this.user,
    this.initialDetails,
    this.createdInvite,
  });

  final String communityId;
  final LostlyApiService api;
  final LostlyUser user;
  final CommunityDetails? initialDetails;
  final CommunityInvite? createdInvite;

  @override
  State<CommunityDetailScreen> createState() => _CommunityDetailScreenState();
}

class _CommunityDetailScreenState extends State<CommunityDetailScreen> {
  CommunityDetails? _details;
  CommunityInvite? _invite;
  String? _error;
  var _loading = true;
  var _tab = 0;

  @override
  void initState() {
    super.initState();
    _details = widget.initialDetails;
    _invite = widget.createdInvite ?? widget.initialDetails?.invite;
    if (_details == null) {
      _load();
    } else {
      _loading = false;
    }
    if (widget.createdInvite != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openInvite();
      });
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final details = await widget.api.getCommunityDetails(widget.communityId);
      if (!mounted) return;
      setState(() {
        _details = details;
        _invite = details.invite ?? _invite;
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

  bool get _isAdmin =>
      _details?.members.any(
        (member) => member.id == widget.user.id && member.role == 'admin',
      ) ??
      false;

  Future<void> _openInvite() async {
    final community = _details?.community;
    if (community == null) return;
    var invite = _invite;
    if (invite == null && _isAdmin) {
      try {
        invite = await widget.api.regenerateCommunityInvite(community.id);
        _invite = invite;
      } on LostlyApiException catch (error) {
        if (mounted) _message(error.message);
        return;
      }
    }
    if (!mounted) return;
    if (invite == null) {
      _message(
        context.tr(
          'Samo administrator može pozivati članove.',
          'Only an admin can invite members.',
        ),
      );
      return;
    }
    await showCommunityInviteSheet(
      context,
      api: widget.api,
      community: community,
      invite: invite,
      isAdmin: _isAdmin,
    );
    if (mounted) _load();
  }

  Future<void> _openEvent(CommunitySummary community) async {
    final event = community.activeEvent;
    if (event == null) return;
    try {
      final fullEvent = await widget.api.getCommunityEvent(event.id);
      if (!mounted) return;
      final showItems = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => CommunityLiveEventScreen(
            community: community,
            event: fullEvent,
            api: widget.api,
          ),
        ),
      );
      if (showItems == true && mounted) {
        setState(() => _tab = 0);
      }
      if (mounted) _load();
    } on LostlyApiException catch (error) {
      if (mounted) _message(error.message);
    }
  }

  Future<void> _createEvent() async {
    final title = TextEditingController();
    final now = DateTime.now();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('Novi događaj', 'New event')),
        content: TextField(
          controller: title,
          autofocus: true,
          decoration: InputDecoration(
            labelText: context.tr('Naziv događaja', 'Event name'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Odustani', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('Kreiraj', 'Create')),
          ),
        ],
      ),
    );
    if (confirmed != true || title.text.trim().isEmpty || !mounted) {
      title.dispose();
      return;
    }
    final center = widget.api.searchLocation ?? const LatLng(43.8566, 18.3976);
    try {
      await widget.api.createCommunityEvent(widget.communityId, {
        'title': title.text.trim(),
        'locationText': context.tr('Odabrana lokacija', 'Selected location'),
        'latitude': center.latitude,
        'longitude': center.longitude,
        'radiusMeters': 400,
        'startsAt': now.toUtc().toIso8601String(),
        'endsAt': now.add(const Duration(days: 1)).toUtc().toIso8601String(),
      });
      if (mounted) await _load();
    } on LostlyApiException catch (error) {
      if (mounted) _message(error.message);
    } finally {
      title.dispose();
    }
  }

  Future<void> _report({CommunityEvent? event}) async {
    final community = _details?.community;
    if (community == null) return;
    final point =
        event == null || event.latitude == null || event.longitude == null
        ? null
        : LatLng(event.latitude!, event.longitude!);
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ReportItemScreen(
          api: widget.api,
          initialCommunityId: community.id,
          initialEventId: event?.id,
          initialLocation: event?.locationText,
          initialCenter: point,
          initialRadiusMeters: event?.radiusMeters,
        ),
      ),
    );
    if (mounted) _load();
  }

  void _message(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final details = _details;
    return Scaffold(
      backgroundColor: context.pageCanvas,
      appBar: AppBar(
        backgroundColor: context.pageCanvas,
        title: Text(
          details?.community.name ?? context.tr('Zajednica', 'Community'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: context.tr('Pozovi članove', 'Invite members'),
            onPressed: _openInvite,
            icon: const Icon(Icons.person_add_alt_1_outlined),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'refresh') _load();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'refresh',
                child: Text(context.tr('Osvježi', 'Refresh')),
              ),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || details == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error ?? context.tr('Nije pronađeno.', 'Not found.')),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _load,
                    child: Text(context.tr('Pokušaj ponovo', 'Try again')),
                  ),
                ],
              ),
            )
          : _body(details),
      bottomNavigationBar: details == null || _loading
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(17, 10, 17, 12),
                color: context.panelColor,
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _openInvite,
                        icon: const Icon(Icons.person_add_alt_1),
                        label: Text(context.tr('Pozovi', 'Invite')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: () =>
                            _report(event: details.community.activeEvent),
                        style: profileButtonStyle(
                          background: LostlyColors.signal,
                        ),
                        child: Text(
                          context.tr('Prijavi u grupi', 'Report in group'),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _body(CommunityDetails details) {
    final community = details.community;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
      children: [
        Row(
          children: [
            _CategoryIcon(category: community.category),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    children: [
                      _tag(
                        context,
                        _categoryName(context, community.category),
                        const Color(0xFFDCE7FF),
                        LostlyColors.info,
                        _categoryIcon(community.category),
                      ),
                      _tag(
                        context,
                        community.isPrivate
                            ? context.tr('Privatna', 'Private')
                            : context.tr('Javna', 'Public'),
                        const Color(0xFFE6E8EA),
                        context.panelMuted,
                        community.isPrivate ? Icons.lock_outline : Icons.public,
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${community.memberCount} ${context.tr('članova', 'members')}'
                    '${community.adminName == null ? '' : ' · ${context.tr('administrator', 'admin')} ${community.adminName}'}',
                    style: TextStyle(color: context.panelMuted, fontSize: 13),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (community.activeEvent case final event?) ...[
          const SizedBox(height: 14),
          ProfileSurface(
            child: InkWell(
              onTap: () => _openEvent(community),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCE7FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.calendar_month_outlined,
                        color: LostlyColors.info,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            event.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${_date(event.startsAt)} · ${community.activeEvent?.locationText ?? context.tr('Zona događaja', 'Event zone')}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: context.panelMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
          ),
        ],
        if (community.matchCount > 0) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: LostlyColors.graphite,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.join_inner, color: LostlyColors.signal),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                          '${community.matchCount} poklapanje u ovoj grupi',
                          '${community.matchCount} matches in this group',
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        context.tr(
                          'Prioritet imaju isti događaj i krug ljudi.',
                          'Same event and community matches are prioritised.',
                        ),
                        style: const TextStyle(
                          color: Color(0xFFBEC4CA),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: LostlyColors.signal),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        _DetailTabs(
          selected: _tab,
          onChanged: (value) => setState(() => _tab = value),
        ),
        const SizedBox(height: 12),
        switch (_tab) {
          0 => _items(details),
          1 => _eventTab(community),
          _ => _members(details),
        },
      ],
    );
  }

  Widget _items(CommunityDetails details) {
    if (details.items.isEmpty) {
      return _empty(
        Icons.inventory_2_outlined,
        context.tr('Nema aktivnih predmeta.', 'No active items yet.'),
      );
    }
    return Column(
      children: [
        for (final item in details.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ProfileSurface(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: item.type == 'FOUND'
                      ? LostlyColors.foundSoft
                      : LostlyColors.lostSoft,
                  child: Icon(
                    item.type == 'FOUND'
                        ? Icons.inventory_2_outlined
                        : Icons.search,
                    color: item.type == 'FOUND'
                        ? LostlyColors.found
                        : LostlyColors.lost,
                  ),
                ),
                title: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${context.categoryLabel(item.category)}${item.location == null ? '' : ' · ${item.location}'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: _tag(
                  context,
                  item.type == 'FOUND'
                      ? context.tr('PRONAĐENO', 'FOUND')
                      : context.tr('IZGUBLJENO', 'LOST'),
                  item.type == 'FOUND' ? LostlyColors.found : LostlyColors.lost,
                  Colors.white,
                  null,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _eventTab(CommunitySummary community) {
    final event = community.activeEvent;
    if (event == null) {
      return Column(
        children: [
          _empty(
            Icons.event_busy_outlined,
            context.tr('Nema aktivnog događaja.', 'No active event.'),
          ),
          if (_isAdmin)
            FilledButton.icon(
              onPressed: _createEvent,
              icon: const Icon(Icons.add),
              label: Text(context.tr('Dodaj događaj', 'Add event')),
            ),
        ],
      );
    }
    return ProfileSurface(
      child: ListTile(
        onTap: () => _openEvent(community),
        leading: const Icon(Icons.event_available, color: LostlyColors.info),
        title: Text(event.title),
        subtitle: Text('${_date(event.startsAt)} – ${_date(event.endsAt)}'),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  Widget _members(CommunityDetails details) => Column(
    children: [
      for (final member in details.members)
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFD8E1E7),
            child: Text(
              member.name.isEmpty
                  ? '?'
                  : member.name.characters.first.toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          title: Text(member.name),
          trailing: member.role == 'admin'
              ? _tag(
                  context,
                  context.tr('ADMIN', 'ADMIN'),
                  const Color(0xFFDCE7FF),
                  LostlyColors.info,
                  Icons.shield_outlined,
                )
              : null,
        ),
    ],
  );

  Widget _empty(IconData icon, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 38),
    child: Column(
      children: [
        Icon(icon, size: 40, color: context.panelMuted),
        const SizedBox(height: 8),
        Text(text, style: TextStyle(color: context.panelMuted)),
      ],
    ),
  );

  String _date(DateTime date) =>
      MaterialLocalizations.of(context).formatShortDate(date.toLocal());
}

class _DetailTabs extends StatelessWidget {
  const _DetailTabs({required this.selected, required this.onChanged});

  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 46,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: context.isDark
          ? Theme.of(context).colorScheme.surfaceContainerHigh
          : const Color(0xFFE2E5E7),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      children: [
        _tab(context, 0, context.tr('Predmeti', 'Items')),
        _tab(context, 1, context.tr('Događaj', 'Event')),
        _tab(context, 2, context.tr('Članovi', 'Members')),
      ],
    ),
  );

  Widget _tab(BuildContext context, int index, String label) => Expanded(
    child: GestureDetector(
      onTap: () => onChanged(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected == index ? context.panelColor : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected == index ? profileShadow : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: selected == index ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}

class CommunityLiveEventScreen extends StatelessWidget {
  const CommunityLiveEventScreen({
    super.key,
    required this.community,
    required this.event,
    required this.api,
  });

  final CommunitySummary community;
  final CommunityEvent event;
  final LostlyApiService api;

  @override
  Widget build(BuildContext context) {
    final center = event.latitude != null && event.longitude != null
        ? LatLng(event.latitude!, event.longitude!)
        : const LatLng(43.8566, 18.3976);
    return Scaffold(
      backgroundColor: context.pageCanvas,
      body: Column(
        children: [
          Expanded(
            flex: 6,
            child: Stack(
              children: [
                FlutterMap(
                  options: MapOptions(initialCenter: center, initialZoom: 15),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'ba.lostly.app',
                    ),
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: center,
                          radius: event.radiusMeters.toDouble(),
                          useRadiusInMeter: true,
                          color: const Color(0x332455C5),
                          borderColor: LostlyColors.info,
                          borderStrokeWidth: 2,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        for (final item in event.items)
                          Marker(
                            point: LatLng(item.latitude, item.longitude),
                            width: 42,
                            height: 48,
                            child: _ReportPin(type: item.type),
                          ),
                        Marker(
                          point: center,
                          width: 130,
                          height: 32,
                          alignment: Alignment.topCenter,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 6,
                            ),
                            decoration: const ShapeDecoration(
                              color: Colors.white,
                              shape: StadiumBorder(),
                            ),
                            child: Text(
                              '${context.tr('Zona događaja', 'Event zone')}, ${event.radiusMeters} m',
                              style: const TextStyle(
                                color: LostlyColors.info,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SimpleAttributionLayer.singleLink(
                      text: '© OpenStreetMap contributors',
                      textStyle: const TextStyle(
                        fontSize: 10,
                        decoration: TextDecoration.underline,
                      ),
                      alignment: Alignment.bottomLeft,
                    ),
                  ],
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: CircleAvatar(
                      backgroundColor: context.panelColor,
                      child: IconButton(
                        tooltip: context.tr('Nazad', 'Back'),
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(17, 14, 17, 10),
              decoration: BoxDecoration(
                color: context.panelColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(22),
                ),
                boxShadow: profileShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _tag(
                        context,
                        context.tr('Događaj uživo', 'Live event'),
                        LostlyColors.signalSoft,
                        LostlyColors.graphite,
                        Icons.event_available,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_date(context, event.startsAt)} · ${_time(event.startsAt)}',
                        style: TextStyle(
                          color: context.panelMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    event.title,
                    style: Theme.of(context).textTheme.displaySmall
                        ?.copyWith(fontSize: 32),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        color: context.panelMuted,
                        size: 17,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${event.locationText ?? context.tr('Lokacija događaja', 'Event location')}, ${community.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: context.panelMuted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _Statistic(
                        color: LostlyColors.lost,
                        value: event.lostCount,
                        label: context.tr('izgubljena', 'lost'),
                      ),
                      const SizedBox(width: 8),
                      _Statistic(
                        color: LostlyColors.found,
                        value: event.foundCount,
                        label: context.tr('pronađena', 'found'),
                      ),
                      const SizedBox(width: 8),
                      _Statistic(
                        color: LostlyColors.info,
                        value: event.matchCount,
                        label: context.tr('poklapanje', 'matches'),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.isDark
                          ? Theme.of(context).colorScheme.surfaceContainerHigh
                          : const Color(0xFFE9ECEE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: context.panelMuted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.tr(
                              'Prijave u zoni dobijaju oznaku događaja i prvo se nude članovima grupe.',
                              'Reports in this zone are tagged to the event and shown to community members first.',
                            ),
                            style: TextStyle(
                              color: context.panelMuted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              color: context.panelColor,
              padding: const EdgeInsets.fromLTRB(17, 6, 17, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(context.tr('Predmeti', 'Items')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => ReportItemScreen(
                            api: api,
                            initialCommunityId: community.id,
                            initialEventId: event.id,
                            initialLocation: event.locationText,
                            initialCenter:
                                event.latitude == null ||
                                    event.longitude == null
                                ? null
                                : LatLng(event.latitude!, event.longitude!),
                            initialRadiusMeters: event.radiusMeters,
                          ),
                        ),
                      ),
                      style: profileButtonStyle(
                        background: LostlyColors.signal,
                      ),
                      child: Text(
                        context.tr('Prijavi na događaju', 'Report at event'),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportPin extends StatelessWidget {
  const _ReportPin({required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    final found = type == 'FOUND';
    return Container(
      decoration: BoxDecoration(
        color: found ? LostlyColors.found : LostlyColors.lost,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: profileShadow,
      ),
      child: Icon(
        found ? Icons.inventory_2_outlined : Icons.search,
        color: Colors.white,
        size: 18,
      ),
    );
  }
}

class _Statistic extends StatelessWidget {
  const _Statistic({
    required this.color,
    required this.value,
    required this.label,
  });

  final Color color;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: context.isDark
            ? Theme.of(context).colorScheme.surfaceContainerHigh
            : const Color(0xFFE9ECEE),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.circle, size: 8, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              '$value $label',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ),
  );
}

class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon({required this.category});

  final String category;

  @override
  Widget build(BuildContext context) => Container(
    width: 54,
    height: 54,
    decoration: BoxDecoration(
      color: const Color(0xFFD3DEE5),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(_categoryIcon(category), color: const Color(0xFF536673)),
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

Widget _tag(
  BuildContext context,
  String label,
  Color background,
  Color foreground,
  IconData? icon,
) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
  decoration: BoxDecoration(
    color: background,
    borderRadius: BorderRadius.circular(14),
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (icon != null) ...[
        Icon(icon, size: 13, color: foreground),
        const SizedBox(width: 4),
      ],
      Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  ),
);

String _date(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatShortDate(date.toLocal());

String _time(DateTime date) =>
    '${date.toLocal().hour.toString().padLeft(2, '0')}:${date.toLocal().minute.toString().padLeft(2, '0')}';
