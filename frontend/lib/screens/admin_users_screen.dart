import 'package:flutter/material.dart';

import '../app/language.dart';
import '../components/profile_surface.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';
import 'admin_moderation_screen.dart';
import 'admin_report_detail.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({
    super.key,
    required this.api,
    this.onChanged,
    this.initialSearch = '',
  });
  final LostlyApiService api;
  final VoidCallback? onChanged;
  final String initialSearch;

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  late Future<Map<String, dynamic>> _future = widget.api.adminRequest(
    'GET',
    '/admin/users',
  );
  late String query = widget.initialSearch;
  String? status;

  Future<void> reload() async {
    setState(() => _future = widget.api.adminRequest('GET', '/admin/users'));
    await _future;
  }

  String statusLabel(String state) => switch (state) {
    'WARNED' => context.tr('Upozoren', 'Warned'),
    'SUSPENDED' => context.tr('Suspendovan', 'Suspended'),
    _ => context.tr('Aktivan', 'Active'),
  };

  Future<void> showPosts(Map<String, dynamic> user) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: profileAppBar(context.tr('Objave korisnika', 'User posts')),
        body: FutureBuilder(
          future: widget.api.adminRequest(
            'GET',
            '/admin/users/${user['id']}/reports',
          ),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  context.tr('Učitavanje nije uspjelo.', 'Loading failed.'),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final reports = adminRows(snapshot.data!['reports']);
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                for (final r in reports)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ProfileSurface(
                      child: ListTile(
                        onTap: () => openAdminReport(
                          context,
                          widget.api,
                          r['id'] as String,
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        leading: const Icon(Icons.inventory_2_outlined),
                        title: Text(r['title'].toString()),
                        subtitle: Text(
                          r['type'] == 'FOUND'
                              ? context.tr('Pronađeno', 'Found')
                              : context.tr('Izgubljeno', 'Lost'),
                        ),
                      ),
                    ),
                  ),
                if (reports.isEmpty)
                  Center(child: Text(context.tr('Nema objava.', 'No posts.'))),
              ],
            );
          },
        ),
      ),
    ),
  );

  Future<void> manage(Map<String, dynamic> user) async {
    final state = user['status'].toString();
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: _avatar(user),
              title: Text(
                user['name'].toString(),
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                context.tr(
                  '${user['warningCount']} upozorenja, ${user['reportCount']} prijava na objave',
                  '${user['warningCount']} warnings, ${user['reportCount']} post reports',
                ),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.article_outlined),
              title: Text(context.tr('Pogledaj objave', 'View posts')),
              onTap: () => Navigator.pop(context, 'posts'),
            ),
            if (user['role'].toString().toLowerCase() != 'admin') ...[
              const Divider(),
              ListTile(
                leading: const Icon(Icons.warning_amber),
                title: Text(context.tr('Pošalji upozorenje', 'Send warning')),
                onTap: () => Navigator.pop(context, 'warn'),
              ),
              const Divider(),
              ListTile(
                iconColor: Theme.of(context).colorScheme.error,
                textColor: Theme.of(context).colorScheme.error,
                leading: Icon(
                  state == 'SUSPENDED' ? Icons.lock_open : Icons.block,
                ),
                title: Text(
                  state == 'SUSPENDED'
                      ? context.tr('Ukini suspenziju', 'Lift suspension')
                      : context.tr('Suspenduj račun', 'Suspend account'),
                ),
                subtitle: state == 'SUSPENDED'
                    ? null
                    : Text(
                        context.tr(
                          'Objave se sakrivaju dok se suspenzija ne ukine',
                          'Posts are hidden until suspension is lifted',
                        ),
                      ),
                onTap: () => Navigator.pop(
                  context,
                  state == 'SUSPENDED' ? 'restore' : 'suspend',
                ),
              ),
            ],
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'posts') {
      await showPosts(user);
      return;
    }
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          action == 'warn'
              ? context.tr('Pošalji upozorenje', 'Send warning')
              : action == 'restore'
              ? context.tr('Ukini suspenziju', 'Lift suspension')
              : context.tr('Suspenduj račun', 'Suspend account'),
        ),
        content: action == 'warn'
            ? TextField(
                controller: controller,
                decoration: InputDecoration(
                  labelText: context.tr('Razlog', 'Reason'),
                ),
                maxLines: 3,
              )
            : Text(user['name'].toString()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('Otkaži', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(context.tr('Potvrdi', 'Confirm')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || reason == null) return;
    try {
      await widget.api.adminRequest(
        'POST',
        '/admin/users/${user['id']}',
        body: {'action': action, 'reason': reason},
      );
      if (mounted) {
        widget.onChanged?.call();
        await reload();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Widget _avatar(Map<String, dynamic> user) {
    final name = user['name']?.toString().trim() ?? '';
    return CircleAvatar(
      radius: 23,
      backgroundColor: const Color(0xFFD8D2EA),
      foregroundColor: const Color(0xFF493B75),
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      ),
    );
  }

  String maskedEmail(String email) {
    final at = email.indexOf('@');
    return at > 0 ? '${email[0]}•••${email.substring(at)}' : email;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: TextButton(
            onPressed: reload,
            child: Text(context.tr('Pokušaj ponovo', 'Try again')),
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final users = adminRows(snapshot.data!['users']);
      final filtered = users
          .where(
            (u) =>
                (status == null || u['status'] == status) &&
                ('${u['name']} ${u['email']}'.toLowerCase().contains(
                  query.toLowerCase(),
                )),
          )
          .toList();
      final warnings = users.where((u) => u['status'] == 'WARNED').length;
      final suspended = users.where((u) => u['status'] == 'SUSPENDED').length;
      return RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              initialValue: widget.initialSearch,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: context.tr('Ime ili email', 'Name or email'),
              ),
              onChanged: (value) => setState(() => query = value),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final value in [null, 'WARNED', 'SUSPENDED'])
                  ChoiceChip(
                    label: Text(
                      value == null
                          ? context.tr('Svi', 'All')
                          : value == 'WARNED'
                          ? context.tr(
                              'Upozoreni $warnings',
                              'Warned $warnings',
                            )
                          : context.tr(
                              'Suspendovani $suspended',
                              'Suspended $suspended',
                            ),
                    ),
                    selected: status == value,
                    onSelected: (_) => setState(() => status = value),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (filtered.isNotEmpty)
              ProfileSurface(
                child: Column(
                  children: [
                    for (final user in filtered) ...[
                      if (user != filtered.first)
                        const Divider(height: 1, indent: 16),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        leading: _avatar(user),
                        title: Text(
                          user['name'].toString(),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${maskedEmail(user['email'].toString())}, ${user['postCount']} ${context.tr('objava', 'posts')}',
                            ),
                            const SizedBox(height: 4),
                            _statusBadge(user['status'].toString()),
                          ],
                        ),
                        trailing: const Icon(Icons.more_vert),
                        onTap: () => manage(user),
                      ),
                    ],
                  ],
                ),
              ),
            if (filtered.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(context.tr('Nema korisnika.', 'No users.')),
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _statusBadge(String status) {
    final color = status == 'WARNED'
        ? LostlyColors.signalSoft
        : status == 'SUSPENDED'
        ? LostlyColors.lostSoft
        : LostlyColors.foundSoft;
    final ink = status == 'WARNED'
        ? const Color(0xFF604700)
        : status == 'SUSPENDED'
        ? const Color(0xFFA92A14)
        : const Color(0xFF07563F);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        statusLabel(status),
        style: TextStyle(fontWeight: FontWeight.w700, color: ink),
      ),
    );
  }
}
