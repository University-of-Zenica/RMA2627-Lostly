import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../app/language.dart';
import '../components/community_layout.dart';
import '../components/profile_surface.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';

class CommunityCreateScreen extends StatefulWidget {
  const CommunityCreateScreen({super.key, required this.api});

  final LostlyApiService api;

  @override
  State<CommunityCreateScreen> createState() => _CommunityCreateScreenState();
}

class _CommunityCreateScreenState extends State<CommunityCreateScreen> {
  final _name = TextEditingController();
  final _eventTitle = TextEditingController();
  late LatLng _center =
      widget.api.searchLocation ?? const LatLng(43.8566, 18.3976);
  late DateTime _startsAt = DateTime.now();
  late DateTime _endsAt = DateTime.now().add(const Duration(days: 1));
  var _radius = 400;
  String _category = 'university';
  String _visibility = 'private';
  var _withEvent = false;
  var _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _eventTitle.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool start}) async {
    final initial = start ? _startsAt : _endsAt;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (!mounted || picked == null) return;
    setState(() {
      if (start) {
        _startsAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _startsAt.hour,
          _startsAt.minute,
        );
        if (!_endsAt.isAfter(_startsAt)) {
          _endsAt = _startsAt.add(const Duration(hours: 2));
        }
      } else {
        _endsAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _endsAt.hour,
          _endsAt.minute,
        );
        if (!_endsAt.isAfter(_startsAt)) {
          _endsAt = _startsAt.add(const Duration(hours: 2));
        }
      }
    });
  }

  Future<void> _changeZone() async {
    final selection = await showDialog<(LatLng, int)>(
      context: context,
      builder: (_) => _CommunityZonePicker(
        center: _center,
        radius: _radius,
        api: widget.api,
      ),
    );
    if (selection != null && mounted) {
      setState(() {
        _center = selection.$1;
        _radius = selection.$2;
      });
    }
  }

  Future<void> _create() async {
    if (_busy) return;
    final name = _name.text.trim();
    if (name.isEmpty) {
      _message(
        context.tr('Unesite naziv zajednice.', 'Enter a community name.'),
      );
      return;
    }
    if (_withEvent && _eventTitle.text.trim().isEmpty) {
      _message(context.tr('Unesite naziv događaja.', 'Enter an event name.'));
      return;
    }
    setState(() => _busy = true);
    try {
      final result = await widget.api.createCommunity(
        name: name,
        category: _category,
        visibility: _visibility,
        event: _withEvent
            ? {
                'title': _eventTitle.text.trim(),
                'latitude': _center.latitude,
                'longitude': _center.longitude,
                'radiusMeters': _radius,
                'startsAt': _startsAt.toUtc().toIso8601String(),
                'endsAt': _endsAt.toUtc().toIso8601String(),
              }
            : null,
      );
      if (mounted) Navigator.pop(context, result);
    } on LostlyApiException {
      if (mounted) {
        _message(
          context.tr(
            'Zajednica nije kreirana. Provjerite unesene podatke i pokušajte ponovo.',
            'Could not create the community. Check the details and try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  String _date(DateTime value) =>
      MaterialLocalizations.of(context).formatShortDate(value);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.pageCanvas,
    appBar: AppBar(
      backgroundColor: context.pageCanvas,
      leading: const CloseButton(),
      title: Text(context.tr('Nova zajednica', 'New community')),
    ),
    body: SafeArea(
      child: CommunityContent(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(17, 8, 17, 18),
                children: [
                  _fieldLabel(context.tr('Naziv', 'Name')),
                  TextField(
                    controller: _name,
                    maxLength: 120,
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: context.tr('Naziv zajednice', 'Community name'),
                      filled: true,
                      fillColor: context.panelColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _fieldLabel(context.tr('Vrsta zajednice', 'Community type')),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      _categoryChip(
                        'school',
                        Icons.school_outlined,
                        'Škola',
                        'School',
                      ),
                      _categoryChip(
                        'university',
                        Icons.account_balance_outlined,
                        'Fakultet',
                        'University',
                      ),
                      _categoryChip(
                        'concert',
                        Icons.music_note,
                        'Koncert',
                        'Concert',
                      ),
                      _categoryChip(
                        'travel',
                        Icons.luggage_outlined,
                        'Putovanje',
                        'Travel',
                      ),
                      _categoryChip(
                        'other',
                        Icons.category_outlined,
                        'Ostalo',
                        'Other',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _fieldLabel(context.tr('Ko može pristupiti', 'Who can join')),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: context.isDark
                          ? Theme.of(context).colorScheme.surfaceContainerHigh
                          : const Color(0xFFE2E5E7),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        _visibilityChoice(
                          'public',
                          Icons.public,
                          context.tr('Javna', 'Public'),
                        ),
                        _visibilityChoice(
                          'private',
                          Icons.lock_outline,
                          context.tr('Privatna', 'Private'),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 14),
                    child: Text(
                      _visibility == 'private'
                          ? context.tr(
                              'Privatnoj zajednici se pristupa samo kodom ili linkom.',
                              'Private communities require an invite code or link.',
                            )
                          : context.tr(
                              'Javna zajednica može se pronaći i u pretrazi.',
                              'Public communities can be discovered.',
                            ),
                      style: TextStyle(fontSize: 12, color: context.panelMuted),
                    ),
                  ),
                  ProfileSurface(
                    child: Column(
                      children: [
                        SwitchListTile(
                          value: _withEvent,
                          onChanged: (value) =>
                              setState(() => _withEvent = value),
                          title: Text(
                            context.tr(
                              'Poveži s događajem',
                              'Link to an event',
                            ),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            context.tr(
                              'Prijave dobijaju zonu i datum događaja.',
                              'Reports get the event zone and date.',
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              color: context.panelMuted,
                            ),
                          ),
                          secondary: const Icon(Icons.event_outlined),
                        ),
                        if (_withEvent) ...[
                          Divider(height: 1, color: context.panelOutline),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                TextField(
                                  controller: _eventTitle,
                                  decoration: InputDecoration(
                                    prefixIcon: const Icon(
                                      Icons.celebration_outlined,
                                    ),
                                    hintText: context.tr(
                                      'Naziv događaja',
                                      'Event name',
                                    ),
                                    filled: true,
                                    fillColor: context.panelColor,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _dateButton(
                                        context.tr('Početak', 'Starts'),
                                        _date(_startsAt),
                                        () => _pickDate(start: true),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _dateButton(
                                        context.tr('Kraj', 'Ends'),
                                        _date(_endsAt),
                                        () => _pickDate(start: false),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                InkWell(
                                  onTap: _changeZone,
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDCE7FF),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.location_on_outlined,
                                          color: LostlyColors.info,
                                          size: 19,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            '${context.tr('Zona događaja', 'Event zone')}, $_radius m',
                                            style: const TextStyle(
                                              color: LostlyColors.info,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          context.tr('Promijeni', 'Change'),
                                          style: const TextStyle(
                                            color: LostlyColors.info,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(17, 8, 17, 18),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _busy ? null : _create,
                  style: profileButtonStyle(background: LostlyColors.signal),
                  child: _busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          context.tr('Kreiraj zajednicu', 'Create community'),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _fieldLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: TextStyle(
        color: context.panelMuted,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _categoryChip(
    String value,
    IconData icon,
    String bosnian,
    String english,
  ) {
    final selected = _category == value;
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => setState(() => _category = value),
      showCheckmark: false,
      avatar: Icon(
        icon,
        size: 17,
        color: selected ? context.pageCanvas : context.panelText,
      ),
      label: Text(context.tr(bosnian, english)),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 12,
        color: selected ? context.pageCanvas : context.panelText,
      ),
      backgroundColor: context.panelColor,
      selectedColor: context.panelText,
      side: BorderSide(color: context.panelOutline),
    );
  }

  Widget _visibilityChoice(String value, IconData icon, String label) =>
      Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _visibility = value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: _visibility == value
                  ? context.panelColor
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
              boxShadow: _visibility == value ? profileShadow : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _dateButton(String title, String value, VoidCallback onTap) =>
      OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          side: BorderSide(color: context.panelOutline),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_month_outlined,
              size: 16,
              color: context.panelMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '$title · $value',
                style: TextStyle(fontSize: 12, color: context.panelText),
              ),
            ),
          ],
        ),
      );
}

class _CommunityZonePicker extends StatefulWidget {
  const _CommunityZonePicker({
    required this.center,
    required this.radius,
    required this.api,
  });

  final LatLng center;
  final int radius;
  final LostlyApiService api;

  @override
  State<_CommunityZonePicker> createState() => _CommunityZonePickerState();
}

class _CommunityZonePickerState extends State<_CommunityZonePicker> {
  late LatLng _center = widget.center;
  late int _radius = widget.radius;

  Future<void> _locate() async {
    final point = await widget.api.locate(requestPermission: true);
    if (mounted && point != null) setState(() => _center = point);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.tr('Zona događaja', 'Event zone')),
    content: SizedBox(
      width: 420,
      height: 440,
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: _center,
                  initialZoom: 14,
                  onTap: (_, point) => setState(() => _center = point),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'ba.lostly.app',
                  ),
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: _center,
                        radius: _radius.toDouble(),
                        useRadiusInMeter: true,
                        color: const Color(0x332455C5),
                        borderColor: LostlyColors.info,
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _center,
                        width: 36,
                        height: 36,
                        child: const Icon(
                          Icons.location_on,
                          color: LostlyColors.info,
                          size: 36,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                tooltip: context.tr('Moja lokacija', 'My location'),
                onPressed: _locate,
                icon: const Icon(Icons.my_location),
              ),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _radius,
                  decoration: InputDecoration(
                    labelText: context.tr('Radijus', 'Radius'),
                  ),
                  items: [
                    for (final radius in [200, 400, 500, 1000])
                      DropdownMenuItem(value: radius, child: Text('$radius m')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _radius = value);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.tr('Odustani', 'Cancel')),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, (_center, _radius)),
        child: Text(context.tr('Sačuvaj zonu', 'Save zone')),
      ),
    ],
  );
}
