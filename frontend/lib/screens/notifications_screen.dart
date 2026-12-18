import '../app/language.dart';
import 'incident_receipt.dart';

import 'package:flutter/material.dart';

import '../components/profile_surface.dart';
import '../models/lostly_notification.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';
import 'profile_screen.dart';
import 'admin_moderation_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.apiService,
    this.messagesOnly = false,
  });

  final LostlyApiService apiService;
  final bool messagesOnly;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<LostlyNotification>> _feed = widget.apiService
      .getNotifications();
  final _read = <String>{};
  bool _saving = false;

  Future<void> _refresh() async {
    final next = widget.apiService.getNotifications();
    setState(() {
      _feed = next;
    });
    try {
      await next;
    } on LostlyApiException {
      // The FutureBuilder displays the retry action.
    }
  }

  Future<void> _markRead(
    List<LostlyNotification> items, {
    String? reportId,
  }) async {
    setState(() => _saving = true);
    try {
      if (items.isNotEmpty) {
        await widget.apiService.markNotificationsRead([
          for (final item in items) item.id,
        ]);
        if (!mounted) return;
        setState(() => _read.addAll(items.map((item) => item.id)));
      }
      if (reportId != null) {
        final reports = await widget.apiService.getMyReports();
        if (!mounted) return;
        final report = reports
            .where((report) => report.id == reportId)
            .firstOrNull;
        if (report != null) {
          await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) =>
                  MyReportScreen(report: report, apiService: widget.apiService),
            ),
          );
          if (mounted) await _refresh();
        }
      }
    } on LostlyApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  bool _isUnread(LostlyNotification item) =>
      item.unread && !_read.contains(item.id);

  Future<void> _openNotification(LostlyNotification item) async {
    await _markRead([
      if (_isUnread(item)) item,
    ], reportId: item.kind == 'incident' ? null : item.reportId);
    if (mounted && item.kind == 'incident') {
      if (item.incidentId case final id? when id.isNotEmpty) {
        await openIncidentReceipt(context, widget.apiService, id);
      } else {
        await openSafetyReports(context, widget.apiService);
      }
      return;
    }
    if (!mounted || item.kind != 'message') return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item.title),
        content: Text(item.body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const LocalizedText('Zatvori', 'Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<LostlyNotification>>(
    future: _feed,
    builder: (context, snapshot) {
      final items = (snapshot.data ?? const <LostlyNotification>[]).where(
        (item) => !widget.messagesOnly || item.kind == 'message',
      );
      final unread = items.where(_isUnread).toList();
      final today = DateUtils.dateOnly(DateTime.now());
      final sections = {
        context.tr('Danas', 'Today'): items.where(
          (item) => DateUtils.isSameDay(item.createdAt.toLocal(), today),
        ),
        context.tr('Ranije', 'Earlier'): items.where(
          (item) => !DateUtils.isSameDay(item.createdAt.toLocal(), today),
        ),
      };
      return Scaffold(
        backgroundColor: context.pageCanvas,
        appBar: profileAppBar(
          widget.messagesOnly
              ? context.tr('Poruke', 'Messages')
              : context.tr('Obavijesti', 'Notifications'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton(
                onPressed: _saving || unread.isEmpty
                    ? null
                    : () => _markRead(unread),
                child: const LocalizedText(
                  'Označi sve',
                  'Mark all read',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              if (snapshot.hasError)
                Center(
                  child: TextButton(
                    onPressed: _refresh,
                    child: const LocalizedText(
                      'Obavijesti nisu učitane. Pokušaj ponovo.',
                      'Could not load notifications. Try again.',
                    ),
                  ),
                )
              else if (!snapshot.hasData)
                const Center(child: CircularProgressIndicator())
              else if (items.isEmpty)
                const Center(
                  child: LocalizedText(
                    'Nemate obavijesti.',
                    'You have no notifications.',
                  ),
                )
              else
                for (final section in sections.entries)
                  if (section.value.isNotEmpty) ...[
                    Text(
                      section.key,
                      style: TextStyle(
                        color: context.panelMuted,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ProfileSurface(
                      child: Column(
                        children: [
                          for (final (index, item)
                              in section.value.indexed) ...[
                            if (index > 0)
                              const Divider(
                                indent: 16,
                                height: 1,
                                color: profileDivider,
                              ),
                            _NotificationRow(
                              item: item,
                              unread: _isUnread(item),
                              today:
                                  section.key == context.tr('Danas', 'Today'),
                              onTap: _saving
                                  ? null
                                  : () => _openNotification(item),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                  ],
            ],
          ),
        ),
      );
    },
  );
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.item,
    required this.unread,
    required this.today,
    this.onTap,
  });

  final LostlyNotification item;
  final bool unread;
  final bool today;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, background, foreground) = switch (item.kind) {
      'incident' => (
        Icons.shield_outlined,
        LostlyColors.lostSoft,
        const Color(0xFFA82C14),
      ),
      'warning' => (
        Icons.warning_amber,
        LostlyColors.signalSoft,
        LostlyColors.graphite,
      ),
      'match' => (Icons.join_inner, LostlyColors.signal, LostlyColors.graphite),
      'message' => (
        Icons.chat_bubble_outline,
        const Color(0xFFCCE1D4),
        const Color(0xFF1B4A33),
      ),
      'accepted' => (
        Icons.check_circle_outline,
        profileMint,
        const Color(0xFF085B47),
      ),
      'rejected' => (
        Icons.cancel_outlined,
        const Color(0xFFFBE1D9),
        const Color(0xFFA82A13),
      ),
      'nearby' => (
        Icons.near_me_outlined,
        profileMint,
        const Color(0xFF085B47),
      ),
      _ => (Icons.schedule, profileDivider, LostlyColors.graphite),
    };
    final date = item.createdAt.toLocal();
    final minutes = DateTime.now().difference(date).inMinutes;
    final time = !today
        ? context.tr(
            '${date.day}. ${date.month}.',
            MaterialLocalizations.of(context).formatShortDate(date),
          )
        : minutes < 1
        ? context.tr('Upravo sada', 'Just now')
        : minutes < 60
        ? context.tr('prije $minutes min', '$minutes min ago')
        : context.tr('prije ${minutes ~/ 60} h', '${minutes ~/ 60} hr ago');
    final title = switch (item.kind) {
      'incident' => context.tr(
        item.title,
        item.title == 'Potrebni su dodatni podaci.'
            ? 'Additional information requested.'
            : 'Safety report reviewed.',
      ),
      'warning' => context.tr(
        'Upozorenje administratora',
        'Administrator warning',
      ),
      'match' => context.tr(
        item.title,
        item.title.replaceFirst('Novo poklapanje', 'New match'),
      ),
      'accepted' => context.tr(item.title, 'Request accepted.'),
      'rejected' => context.tr(item.title, 'Request declined.'),
      'nearby' => context.tr(item.title, 'New items nearby.'),
      'reminder' => context.tr(item.title, 'Report open for 30 days.'),
      _ => item.title,
    };
    final body = item.kind == 'warning'
        ? item.body
              .split(', ')
              .map((reason) => moderationReason(context, reason))
              .join(', ')
        : context.tr(item.body, switch (item.kind) {
            'message' => item.body.replaceFirst(
              'vam je poslao poruku:',
              'sent you a message:',
            ),
            'match' => item.body.replaceFirst(
              'za vašu prijavu',
              'for your report',
            ),
            'accepted' => 'Arrange to pick up the item.',
            'rejected' => 'You can send a new request with more details.',
            'nearby' => item.body.replaceFirst(
              'novih prijava u vašem području',
              'new reports in your area',
            ),
            'reminder' => 'Is your report still active?',
            _ => item.body,
          });
    return Material(
      color: unread
          ? context.isDark
                ? Theme.of(context).colorScheme.secondaryContainer
                : const Color(0xFFFFFBEB)
          : context.panelColor,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(
                    item.kind == 'message' ? 20 : 12,
                  ),
                ),
                alignment: Alignment.center,
                child: item.kind == 'message'
                    ? Text(
                        item.title.characters.first.toUpperCase(),
                        style: TextStyle(
                          color: foreground,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : Icon(icon, color: foreground, size: 23),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        style: TextStyle(
                          color: unread
                              ? context.panelText
                              : context.panelMuted,
                          fontSize: 14,
                          height: 1.43,
                        ),
                        children: [
                          TextSpan(
                            text: title,
                            style: TextStyle(
                              color: context.panelText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          TextSpan(text: ' $body'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      time,
                      style: TextStyle(color: context.panelMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (unread) ...[
                const SizedBox(width: 8),
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Icon(
                    Icons.circle,
                    size: 8,
                    color: LostlyColors.lost,
                    semanticLabel: 'Nepročitano',
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
