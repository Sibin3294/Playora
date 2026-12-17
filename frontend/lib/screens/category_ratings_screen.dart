import 'package:flutter/material.dart';
import 'package:guess_game/catalog/game_catalog.dart';
import 'package:guess_game/ratings/category_ratings.dart';
import 'package:guess_game/theme/game_theme.dart';
import 'package:guess_game/widgets/category_rating_prompt.dart';
import 'package:guess_game/widgets/game_background.dart';

class CategoryRatingsScreen extends StatefulWidget {
  const CategoryRatingsScreen({super.key, required this.category});

  final GameCategory category;

  static Route<void> route(GameCategory category) {
    return FadeScaleRoute(page: CategoryRatingsScreen(category: category));
  }

  @override
  State<CategoryRatingsScreen> createState() => _CategoryRatingsScreenState();
}

class _CategoryRatingsScreenState extends State<CategoryRatingsScreen> {
  bool _loading = true;
  String? _error;
  CategoryRatingSummary _summary =
      const CategoryRatingSummary(average: 0, count: 0);
  List<CategoryRatingEntry> _ratings = const [];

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
      final result = await CategoryRatings.instance
          .fetchCategoryReviews(widget.category.id);
      if (!mounted) return;
      setState(() {
        _summary = result.summary;
        _ratings = result.ratings;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load ratings right now.';
        _summary = CategoryRatings.instance.summaryFor(widget.category.id);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.category.accent;
    return GameBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: GameColors.text,
          elevation: 0,
          title: Text('RATINGS', style: hudLabelStyle(size: 12)),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: panelDecoration(glow: accent),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.category.title,
                        style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      CategoryStarsRow(summary: _summary, accent: accent),
                      const SizedBox(height: 8),
                      Text(
                        _summary.hasRatings
                            ? 'Average from ${_summary.count} player${_summary.count == 1 ? '' : 's'}'
                            : 'No ratings from players yet.',
                        style: TextStyle(color: GameColors.mute),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'PLAYER RATINGS',
                  style: hudLabelStyle(color: accent, size: 11),
                ),
                const SizedBox(height: 10),
                if (_loading)
                  Expanded(
                    child: Center(
                      child: CircularProgressIndicator(color: GameColors.readable(GameColors.cyan)),
                    ),
                  )
                else if (_error != null && _ratings.isEmpty)
                  Expanded(
                    child: Center(
                      child: Text(
                        _error!,
                        style: TextStyle(color: GameColors.readable(GameColors.coral)),
                      ),
                    ),
                  )
                else if (_ratings.isEmpty)
                  Expanded(
                    child: Center(
                      child: Text(
                        'Be the first to rate this world.',
                        style: TextStyle(color: GameColors.mute),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.separated(
                      itemCount: _ratings.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final rating = _ratings[index];
                        return _RatingTile(rating: rating, accent: accent);
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RatingTile extends StatelessWidget {
  const _RatingTile({required this.rating, required this.accent});

  final CategoryRatingEntry rating;
  final Color accent;

  String get _initials {
    final parts = rating.playerName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: panelDecoration(glow: accent.withOpacity(0.35)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: accent.withOpacity(0.18),
            foregroundColor: accent,
            child: Text(
              _initials,
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              rating.playerName,
              style: TextStyle(
                color: GameColors.text,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                Icon(
                  i <= rating.stars
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 16,
                  color: i <= rating.stars ? GameColors.gold : GameColors.mute,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
