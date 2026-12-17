import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:playora_admin/session/admin_session.dart';
import 'package:playora_admin/theme/admin_theme.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.onOpenTab});

  /// Shell tab indices: 1 Users, 2 Sports, 3 Puzzles, 4 Categories.
  final ValueChanged<int>? onOpenTab;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _overview;
  String? _error;
  bool _loading = true;

  final _noteCtrl = TextEditingController();
  final _checklist = <String, bool>{
    'Review IPL squads after Wikipedia sync': false,
    'Spot-check Face Reveal puzzles': false,
    'Confirm hub category titles/taglines': false,
    'Smoke-test player app catalog load': false,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final overview = await AdminSession.instance.api.overview();
      if (!mounted) return;
      setState(() {
        _overview = overview;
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

  int _n(Map<String, dynamic> counts, String key) {
    final raw = counts[key];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse('$raw') ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final counts = (_overview?['counts'] as Map<String, dynamic>?) ?? {};
    final users = _n(counts, 'users');
    final accounts = _n(counts, 'accounts');
    final guests = _n(counts, 'guests');
    final games = _n(counts, 'games');
    final categories = _n(counts, 'categories');
    final facePuzzles = _n(counts, 'facePuzzles');
    final huntLevels = _n(counts, 'huntLevels');
    final nationalTeams = _n(counts, 'nationalTeams');
    final iplTeams = _n(counts, 'iplTeams');
    final venues = _n(counts, 'venues');

    final catalogBars = [
      _BarDatum('Puzzles', facePuzzles, const Color(0xFF33F0FF)),
      _BarDatum('IPL', iplTeams, const Color(0xFFFFD166)),
      _BarDatum('National', nationalTeams, const Color(0xFF7CFF6B)),
      _BarDatum('Venues', venues, const Color(0xFF8B5CFF)),
      _BarDatum('Hunts', huntLevels, const Color(0xFFFF5D73)),
      _BarDatum('Cats', categories, const Color(0xFF5B8CFF)),
    ];

    final checked = _checklist.values.where((v) => v).length;
    final wide = MediaQuery.sizeOf(context).width >= 1100;

    return RefreshIndicator(
      color: AdminColors.accent,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Overview',
                      style: TextStyle(
                        color: AdminColors.text,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Live catalog + player stats from the API.',
                      style: TextStyle(color: AdminColors.mute),
                    ),
                  ],
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: _loading ? null : _load,
                icon: _loading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
                label: Text(_loading ? 'Loading' : 'Refresh'),
              ),
            ],
          ),
          const SizedBox(height: 22),
          if (_error != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AdminColors.danger),
                ),
              ),
            )
          else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final cardW = constraints.maxWidth >= 900
                    ? (constraints.maxWidth - 42) / 4
                    : constraints.maxWidth >= 560
                        ? (constraints.maxWidth - 14) / 2
                        : constraints.maxWidth;
                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    _KpiCard(
                      width: cardW,
                      label: 'Total users',
                      value: '$users',
                      hint: '$accounts accounts · $guests guests',
                      icon: Icons.groups_rounded,
                      color: AdminColors.accent,
                    ),
                    _KpiCard(
                      width: cardW,
                      label: 'Registered',
                      value: '$accounts',
                      hint: users == 0
                          ? 'No players yet'
                          : '${((accounts / math.max(users, 1)) * 100).round()}% of users',
                      icon: Icons.verified_user_outlined,
                      color: AdminColors.ok,
                    ),
                    _KpiCard(
                      width: cardW,
                      label: 'Guests',
                      value: '$guests',
                      hint: 'Device-only sessions',
                      icon: Icons.person_outline_rounded,
                      color: const Color(0xFFFFD166),
                    ),
                    _KpiCard(
                      width: cardW,
                      label: 'Live games',
                      value: '$games',
                      hint: '$categories hub categories',
                      icon: Icons.sports_esports_outlined,
                      color: const Color(0xFF8B5CFF),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: _ChartCard(
                      title: 'Catalog inventory',
                      subtitle: 'Content counts published to the player app',
                      child: SizedBox(
                        height: 240,
                        child: _BarChart(data: catalogBars),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 4,
                    child: _ChartCard(
                      title: 'Player mix',
                      subtitle: 'Accounts vs guest sessions',
                      child: SizedBox(
                        height: 240,
                        child: _DonutChart(
                          slices: [
                            _Slice(
                              'Accounts',
                              accounts.toDouble(),
                              AdminColors.ok,
                            ),
                            _Slice(
                              'Guests',
                              guests.toDouble(),
                              const Color(0xFFFFD166),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              )
            else ...[
              _ChartCard(
                title: 'Catalog inventory',
                subtitle: 'Content counts published to the player app',
                child: SizedBox(
                  height: 240,
                  child: _BarChart(data: catalogBars),
                ),
              ),
              const SizedBox(height: 14),
              _ChartCard(
                title: 'Player mix',
                subtitle: 'Accounts vs guest sessions',
                child: SizedBox(
                  height: 240,
                  child: _DonutChart(
                    slices: [
                      _Slice('Accounts', accounts.toDouble(), AdminColors.ok),
                      _Slice(
                        'Guests',
                        guests.toDouble(),
                        const Color(0xFFFFD166),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _OpsChecklistCard(
                      checklist: _checklist,
                      checked: checked,
                      onToggle: (key, value) {
                        setState(() => _checklist[key] = value);
                      },
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _QuickActionsForm(
                      noteCtrl: _noteCtrl,
                      onOpenTab: widget.onOpenTab,
                      onSaved: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Ops note saved for this session.'),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              )
            else ...[
              _OpsChecklistCard(
                checklist: _checklist,
                checked: checked,
                onToggle: (key, value) {
                  setState(() => _checklist[key] = value);
                },
              ),
              const SizedBox(height: 14),
              _QuickActionsForm(
                noteCtrl: _noteCtrl,
                onOpenTab: widget.onOpenTab,
                onSaved: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Ops note saved for this session.'),
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: 14),
            const _PublishInfoCard(),
          ],
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.width,
    required this.label,
    required this.value,
    required this.hint,
    required this.icon,
    required this.color,
  });

  final double width;
  final String label;
  final String value;
  final String hint;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color, size: 18),
                  ),
                  const Spacer(),
                  Text(
                    label.toUpperCase(),
                    style: const TextStyle(
                      color: AdminColors.mute,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                hint,
                style: const TextStyle(
                  color: AdminColors.mute,
                  fontSize: 12,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AdminColors.text,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(color: AdminColors.mute, fontSize: 12),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

class _BarDatum {
  const _BarDatum(this.label, this.value, this.color);
  final String label;
  final int value;
  final Color color;
}

class _BarChart extends StatelessWidget {
  const _BarChart({required this.data});

  final List<_BarDatum> data;

  @override
  Widget build(BuildContext context) {
    final maxValue = data.fold<int>(0, (m, d) => math.max(m, d.value));
    return Column(
      children: [
        Expanded(
          child: CustomPaint(
            painter: _BarChartPainter(data: data, maxValue: math.max(maxValue, 1)),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            for (final d in data)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: d.color,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${d.label} ${d.value}',
                    style: const TextStyle(
                      color: AdminColors.mute,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _BarChartPainter extends CustomPainter {
  _BarChartPainter({required this.data, required this.maxValue});

  final List<_BarDatum> data;
  final int maxValue;

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    final axis = Paint()
      ..color = AdminColors.border
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height - 22),
      Offset(size.width, size.height - 22),
      axis,
    );

    final chartH = size.height - 36;
    const gap = 14.0;
    final barW = (size.width - gap * (data.length + 1)) / data.length;

    for (var i = 0; i < data.length; i++) {
      final d = data[i];
      final h = (d.value / maxValue) * chartH;
      final x = gap + i * (barW + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, size.height - 22 - h, barW, h),
        const Radius.circular(8),
      );
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [d.color.withOpacity(0.35), d.color],
        ).createShader(rect.outerRect);
      canvas.drawRRect(rect, paint);

      final tp = TextPainter(
        text: TextSpan(
          text: '${d.value}',
          style: TextStyle(
            color: d.color,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: barW);
      tp.paint(
        canvas,
        Offset(x + (barW - tp.width) / 2, size.height - 22 - h - 16),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) =>
      oldDelegate.data != data || oldDelegate.maxValue != maxValue;
}

class _Slice {
  const _Slice(this.label, this.value, this.color);
  final String label;
  final double value;
  final Color color;
}

class _DonutChart extends StatelessWidget {
  const _DonutChart({required this.slices});

  final List<_Slice> slices;

  @override
  Widget build(BuildContext context) {
    final total = slices.fold<double>(0, (s, e) => s + e.value);
    return Row(
      children: [
        Expanded(
          child: CustomPaint(
            painter: _DonutPainter(slices: slices, total: math.max(total, 1)),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${total.round()}',
                    style: const TextStyle(
                      color: AdminColors.text,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Text(
                    'players',
                    style: TextStyle(
                      color: AdminColors.mute,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final s in slices) ...[
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: s.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${s.label}: ${s.value.round()}',
                    style: const TextStyle(
                      color: AdminColors.mute,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.slices, required this.total});

  final List<_Slice> slices;
  final double total;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: side * 0.82,
      height: side * 0.82,
    );
    var start = -math.pi / 2;
    for (final s in slices) {
      final sweep = (s.value / total) * math.pi * 2;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.14
        ..strokeCap = StrokeCap.butt
        ..color = s.color;
      canvas.drawArc(rect, start, sweep == 0 ? 0.001 : sweep, false, paint);
      start += sweep;
    }
    if (slices.every((s) => s.value <= 0)) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.14
        ..color = AdminColors.border;
      canvas.drawArc(rect, 0, math.pi * 2, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.slices != slices || oldDelegate.total != total;
}

class _OpsChecklistCard extends StatelessWidget {
  const _OpsChecklistCard({
    required this.checklist,
    required this.checked,
    required this.onToggle,
  });

  final Map<String, bool> checklist;
  final int checked;
  final void Function(String key, bool value) onToggle;

  @override
  Widget build(BuildContext context) {
    final progress = checked / checklist.length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Release checklist',
                    style: TextStyle(
                      color: AdminColors.text,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                Text(
                  '$checked / ${checklist.length}',
                  style: const TextStyle(
                    color: AdminColors.accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: AdminColors.border,
                color: AdminColors.accent,
              ),
            ),
            const SizedBox(height: 8),
            for (final entry in checklist.entries)
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AdminColors.accent,
                value: entry.value,
                onChanged: (v) => onToggle(entry.key, v ?? false),
                title: Text(
                  entry.key,
                  style: const TextStyle(
                    color: AdminColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionsForm extends StatelessWidget {
  const _QuickActionsForm({
    required this.noteCtrl,
    required this.onOpenTab,
    required this.onSaved,
  });

  final TextEditingController noteCtrl;
  final ValueChanged<int>? onOpenTab;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Quick actions',
              style: TextStyle(
                color: AdminColors.text,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Jump into editors or leave a session ops note.',
              style: TextStyle(color: AdminColors.mute, fontSize: 12),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ActionChip(
                  label: 'Manage users',
                  icon: Icons.people_alt_outlined,
                  onTap: () => onOpenTab?.call(1),
                ),
                _ActionChip(
                  label: 'Sports rosters',
                  icon: Icons.sports_cricket_outlined,
                  onTap: () => onOpenTab?.call(2),
                ),
                _ActionChip(
                  label: 'Face puzzles',
                  icon: Icons.face_retouching_natural,
                  onTap: () => onOpenTab?.call(3),
                ),
                _ActionChip(
                  label: 'Categories',
                  icon: Icons.category_outlined,
                  onTap: () => onOpenTab?.call(4),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: noteCtrl,
              maxLines: 3,
              style: const TextStyle(color: AdminColors.text),
              decoration: const InputDecoration(
                labelText: 'Ops note',
                hintText: 'e.g. Synced IPL 2026 squads — review overseas flags',
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: () {
                  if (noteCtrl.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Add a short ops note first.')),
                    );
                    return;
                  }
                  onSaved();
                },
                icon: const Icon(Icons.bookmark_added_outlined),
                label: const Text('Save note'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 16, color: AdminColors.accent),
      label: Text(label),
      labelStyle: const TextStyle(
        color: AdminColors.text,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      backgroundColor: AdminColors.bg,
      side: const BorderSide(color: AdminColors.border),
      onPressed: onTap,
    );
  }
}

class _PublishInfoCard extends StatelessWidget {
  const _PublishInfoCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'How publishing works',
              style: TextStyle(
                color: AdminColors.text,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Edits in Admin write to backend catalog JSON and refresh the in-memory API cache. '
              'The player app picks them up on the next /api/catalog load (app restart or catalog refresh). '
              'New game types still need a Flutter screen wired in the player app.',
              style: TextStyle(
                color: AdminColors.mute,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
