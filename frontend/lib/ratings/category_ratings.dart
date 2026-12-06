import 'package:flutter/foundation.dart';
import 'package:guess_game/api/game_api.dart';
import 'package:guess_game/api/game_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CategoryRatingSummary {
  const CategoryRatingSummary({
    required this.average,
    required this.count,
  });

  final double average;
  final int count;

  bool get hasRatings => count > 0;
}

class CategoryRatingEntry {
  const CategoryRatingEntry({
    required this.id,
    required this.playerId,
    required this.playerName,
    required this.stars,
    required this.updatedAt,
  });

  final String id;
  final String playerId;
  final String playerName;
  final int stars;
  final DateTime updatedAt;
}

/// Aggregated 1–5 star ratings per hub category (server-backed when online).
class CategoryRatings extends ChangeNotifier {
  CategoryRatings._();

  static final CategoryRatings instance = CategoryRatings._();

  static const _sumPrefix = 'playora_cat_rating_sum_v1_';
  static const _countPrefix = 'playora_cat_rating_count_v1_';

  final Map<String, int> _sums = {};
  final Map<String, int> _counts = {};
  final Set<String> _promptedThisSession = {};

  bool loaded = false;

  Future<void> ensureLoaded() async {
    if (loaded) return;
    await _loadLocal();
    loaded = true;
    notifyListeners();
    // Refresh from server in the background.
    // ignore: unawaited_futures
    refreshFromServer();
  }

  Future<void> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      if (key.startsWith(_sumPrefix)) {
        final id = key.substring(_sumPrefix.length);
        _sums[id] = prefs.getInt(key) ?? 0;
      } else if (key.startsWith(_countPrefix)) {
        final id = key.substring(_countPrefix.length);
        _counts[id] = prefs.getInt(key) ?? 0;
      }
    }
  }

  Future<void> refreshFromServer() async {
    if (GameSession.forceLocal) return;
    try {
      final summaries = await GameApi().fetchRatingSummaries();
      for (final item in summaries) {
        final id = item['categoryId'] as String? ?? '';
        if (id.isEmpty) continue;
        final average = (item['average'] as num?)?.toDouble() ?? 0;
        final count = (item['count'] as num?)?.toInt() ?? 0;
        _counts[id] = count;
        _sums[id] = count <= 0 ? 0 : (average * count).round();
      }
      await _persistAllLocal();
      notifyListeners();
    } catch (_) {
      // Keep cached local averages when offline.
    }
  }

  Future<void> _persistAllLocal() async {
    final prefs = await SharedPreferences.getInstance();
    for (final entry in _counts.entries) {
      await prefs.setInt('$_countPrefix${entry.key}', entry.value);
      await prefs.setInt('$_sumPrefix${entry.key}', _sums[entry.key] ?? 0);
    }
  }

  CategoryRatingSummary summaryFor(String categoryId) {
    final count = _counts[categoryId] ?? 0;
    if (count <= 0) {
      return const CategoryRatingSummary(average: 0, count: 0);
    }
    final sum = _sums[categoryId] ?? 0;
    return CategoryRatingSummary(average: sum / count, count: count);
  }

  bool shouldPrompt(String categoryId) =>
      !_promptedThisSession.contains(categoryId);

  void markPrompted(String categoryId) =>
      _promptedThisSession.add(categoryId);

  Future<void> addRating(String categoryId, int stars) async {
    final clamped = stars.clamp(1, 5);
    await ensureLoaded();

    final session = GameSession.instance;
    if (session.hasServerPlayer && session.playerId != null) {
      try {
        final result = await GameApi().submitCategoryRating(
          categoryId: categoryId,
          playerId: session.playerId!,
          stars: clamped,
        );
        final average = (result['average'] as num?)?.toDouble() ?? 0;
        final count = (result['count'] as num?)?.toInt() ?? 0;
        _counts[categoryId] = count;
        _sums[categoryId] = count <= 0 ? 0 : (average * count).round();
        await _persistAllLocal();
        notifyListeners();
        return;
      } catch (_) {
        // Fall through to local-only if server rejects.
      }
    }

    _sums[categoryId] = (_sums[categoryId] ?? 0) + clamped;
    _counts[categoryId] = (_counts[categoryId] ?? 0) + 1;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('$_sumPrefix$categoryId', _sums[categoryId]!);
    await prefs.setInt('$_countPrefix$categoryId', _counts[categoryId]!);
    notifyListeners();
  }

  Future<({CategoryRatingSummary summary, List<CategoryRatingEntry> ratings})>
      fetchCategoryReviews(String categoryId) async {
    final body = await GameApi().fetchCategoryRatings(categoryId);
    final average = (body['average'] as num?)?.toDouble() ?? 0;
    final count = (body['count'] as num?)?.toInt() ?? 0;
    final raw = body['ratings'] as List<dynamic>? ?? const [];
    final ratings = [
      for (final item in raw)
        if (item is Map<String, dynamic>)
          CategoryRatingEntry(
            id: item['id'] as String? ?? '',
            playerId: item['playerId'] as String? ?? '',
            playerName: (item['playerName'] as String?)?.trim().isNotEmpty == true
                ? item['playerName'] as String
                : 'Player',
            stars: (item['stars'] as num?)?.toInt() ?? 0,
            updatedAt: DateTime.tryParse(item['updatedAt'] as String? ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0),
          ),
    ];

    _counts[categoryId] = count;
    _sums[categoryId] = count <= 0 ? 0 : (average * count).round();
    await _persistAllLocal();
    notifyListeners();

    return (
      summary: CategoryRatingSummary(average: average, count: count),
      ratings: ratings,
    );
  }
}
