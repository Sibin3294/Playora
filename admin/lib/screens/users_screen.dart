import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:playora_admin/session/admin_session.dart';
import 'package:playora_admin/theme/admin_theme.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _search = TextEditingController();
  String _kind = 'all';
  bool _loading = true;
  String? _error;
  String? _message;
  List<Map<String, dynamic>> _users = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final body = await AdminSession.instance.api.listUsers(
        q: _search.text,
        kind: _kind,
      );
      final raw = body['users'] as List<dynamic>? ?? const [];
      if (!mounted) return;
      setState(() {
        _users = [
          for (final item in raw)
            if (item is Map<String, dynamic>) Map<String, dynamic>.from(item),
        ];
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _editUser(Map<String, dynamic> user) async {
    final name = TextEditingController(text: '${user['name'] ?? ''}');
    final points = TextEditingController(text: '${user['totalPoints'] ?? 0}');
    final level =
        TextEditingController(text: '${user['selectedLevelId'] ?? 1}');
    var campaignCleared = user['campaignCleared'] == true;

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            return AlertDialog(
              backgroundColor: AdminColors.panel,
              title: Text(user['isGuest'] == true ? 'Edit guest' : 'Edit user'),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: name,
                      decoration: const InputDecoration(labelText: 'Name'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: points,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration:
                          const InputDecoration(labelText: 'Total points'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: level,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration:
                          const InputDecoration(labelText: 'Selected level'),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Campaign cleared'),
                      value: campaignCleared,
                      onChanged: (value) =>
                          setLocal(() => campaignCleared = value),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (ok != true) {
      name.dispose();
      points.dispose();
      level.dispose();
      return;
    }

    try {
      final updated = await AdminSession.instance.api.updateUser(
        '${user['id']}',
        {
          'name': name.text.trim(),
          'totalPoints': int.tryParse(points.text) ?? 0,
          'selectedLevelId': int.tryParse(level.text) ?? 1,
          'campaignCleared': campaignCleared,
        },
      );
      if (!mounted) return;
      setState(() {
        final index = _users.indexWhere((row) => row['id'] == user['id']);
        if (index >= 0) {
          _users[index] = updated;
        }
        _message = 'Updated ${updated['name'] ?? updated['email'] ?? 'user'}.';
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      name.dispose();
      points.dispose();
      level.dispose();
    }
  }

  Future<void> _deleteUser(Map<String, dynamic> user) async {
    final label = user['email'] ?? user['name'] ?? user['id'];
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AdminColors.panel,
          title: const Text('Delete user?'),
          content: Text(
            'This permanently deletes $label plus their hunts and ratings.',
            style: const TextStyle(color: AdminColors.mute),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'Delete',
                style: TextStyle(color: AdminColors.danger),
              ),
            ),
          ],
        );
      },
    );
    if (ok != true) return;

    try {
      await AdminSession.instance.api.deleteUser('${user['id']}');
      if (!mounted) return;
      setState(() {
        _users.removeWhere((row) => row['id'] == user['id']);
        _message = 'Deleted $label.';
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Users',
                  style: TextStyle(
                    color: AdminColors.text,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                onPressed: _loading ? null : _load,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Registered accounts and guest players from the live API.',
            style: TextStyle(color: AdminColors.mute),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 280,
                child: TextField(
                  controller: _search,
                  decoration: const InputDecoration(
                    hintText: 'Search name, email, device…',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                  onSubmitted: (_) => _load(),
                ),
              ),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'all', label: Text('All')),
                  ButtonSegment(value: 'account', label: Text('Accounts')),
                  ButtonSegment(value: 'guest', label: Text('Guests')),
                ],
                selected: {_kind},
                onSelectionChanged: (value) {
                  setState(() => _kind = value.first);
                  _load();
                },
              ),
              FilledButton.icon(
                onPressed: _loading ? null : _load,
                icon: const Icon(Icons.filter_alt_rounded),
                label: const Text('Apply'),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AdminColors.danger)),
          ],
          if (_message != null) ...[
            const SizedBox(height: 12),
            Text(_message!, style: const TextStyle(color: AdminColors.ok)),
          ],
          const SizedBox(height: 16),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _users.isEmpty
                    ? const Center(
                        child: Text(
                          'No users found.',
                          style: TextStyle(color: AdminColors.mute),
                        ),
                      )
                    : ListView.separated(
                        itemCount: _users.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final user = _users[index];
                          final isGuest = user['isGuest'] == true;
                          final title = (user['name'] as String?)?.trim().isNotEmpty ==
                                  true
                              ? user['name'] as String
                              : (isGuest ? 'Guest' : 'Player');
                          final subtitle = isGuest
                              ? 'Guest · device ${user['deviceId'] ?? '—'}'
                              : '${user['email']} · ${user['totalPoints'] ?? 0} pts';
                          return Container(
                            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                            decoration: BoxDecoration(
                              color: AdminColors.panel,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AdminColors.border),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor:
                                      AdminColors.accent.withOpacity(0.15),
                                  foregroundColor: AdminColors.accent,
                                  child: Text(
                                    title.substring(0, 1).toUpperCase(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              title,
                                              style: const TextStyle(
                                                color: AdminColors.text,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isGuest
                                                  ? AdminColors.mute
                                                      .withOpacity(0.15)
                                                  : AdminColors.accent
                                                      .withOpacity(0.15),
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                            child: Text(
                                              isGuest ? 'GUEST' : 'ACCOUNT',
                                              style: TextStyle(
                                                color: isGuest
                                                    ? AdminColors.mute
                                                    : AdminColors.accent,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        subtitle,
                                        style: const TextStyle(
                                          color: AdminColors.mute,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Hunts ${user['huntCount'] ?? 0} · Level ${user['selectedLevelId'] ?? 1}'
                                        '${user['campaignCleared'] == true ? ' · Campaign cleared' : ''}',
                                        style: TextStyle(
                                          color: AdminColors.mute.withOpacity(0.85),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit',
                                  onPressed: () => _editUser(user),
                                  icon: const Icon(Icons.edit_rounded),
                                ),
                                IconButton(
                                  tooltip: 'Delete',
                                  onPressed: () => _deleteUser(user),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AdminColors.danger,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
