import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/hevy_routine.dart';
import '../models/workout.dart';

enum HevyProblem {
  key('Hevy didn\'t accept that key. Copy it again, and check your Pro is active.'),
  busy('Hevy asked for a break. Try again in a minute.'),
  offline('Couldn\'t reach Hevy. Check your connection.'),
  server('Hevy had a problem. Try again later.');

  final String text;
  const HevyProblem(this.text);
}

class HevyException implements Exception {
  final HevyProblem problem;
  const HevyException(this.problem);
}

/// Workouts that changed, newest state of each: null means deleted.
typedef WorkoutChanges = Map<String, Workout?>;

/// Read-only use of Hevy's public API (api.hevyapp.com/docs, needs Hevy Pro).
class HevyClient {
  final http.Client _http;
  HevyClient([http.Client? client]) : _http = client ?? http.Client();

  static const _pageSize = 10; // the most Hevy allows

  Future<Map<String, dynamic>?> _get(String key, String path, [Map<String, String> query = const {}]) async {
    final http.Response r;
    try {
      r = await _http.get(Uri.https('api.hevyapp.com', path, query.isEmpty ? null : query),
          headers: {'api-key': key, 'accept': 'application/json'}).timeout(const Duration(seconds: 25));
    } catch (_) {
      throw const HevyException(HevyProblem.offline);
    }
    if (r.statusCode == 404) return null; // how Hevy says a page is past the end
    if (r.statusCode == 401 || r.statusCode == 403) throw const HevyException(HevyProblem.key);
    if (r.statusCode == 429) throw const HevyException(HevyProblem.busy);
    try {
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      // not JSON: fall through
    }
    throw const HevyException(HevyProblem.server);
  }

  Future<void> _pages(String key, String path, String list, void Function(Map<String, dynamic>) each,
      [Map<String, String> query = const {}]) async {
    for (var page = 1; page <= 500; page++) {
      final j = await _get(key, path, {...query, 'page': '$page', 'pageSize': '$_pageSize'});
      final items = j?[list];
      if (items is! List || items.isEmpty) return;
      for (final i in items) {
        if (i is Map<String, dynamic>) each(i);
      }
      final last = j!['page_count'];
      if (last is num && page >= last) return;
    }
  }

  /// Checks the key. Returns the account's name.
  Future<String> name(String key) async {
    final j = await _get(key, '/v1/user/info');
    final user = j?['data'] is Map ? j!['data'] : j;
    return '${user?['name'] ?? user?['username'] ?? ''}';
  }

  Future<WorkoutChanges> allWorkouts(String key) async {
    final out = <String, Workout?>{};
    await _pages(key, '/v1/workouts', 'workouts', (j) {
      final w = Workout.fromHevy(j);
      if (w != null) out[w.id] = w;
    });
    return out;
  }

  Future<WorkoutChanges> changesSince(String key, DateTime since) async {
    final out = <String, Workout?>{};
    // Newest first, so the first thing said about a workout is what holds.
    await _pages(key, '/v1/workouts/events', 'events', (e) {
      if (e['type'] == 'deleted') {
        if (e['id'] is String) out.putIfAbsent(e['id'], () => null);
      } else {
        final w = Workout.fromHevy(e['workout']);
        if (w != null) out.putIfAbsent(w.id, () => w);
      }
    }, {'since': since.toUtc().toIso8601String()});
    return out;
  }

  Future<List<HevyRoutine>> routines(String key) async {
    final out = <HevyRoutine>[];
    await _pages(key, '/v1/routines', 'routines', (j) {
      final r = HevyRoutine.fromHevy(j);
      if (r != null && r.exercises.isNotEmpty) out.add(r);
    });
    return out;
  }

  /// Body weight by date, yyyy-MM-dd.
  Future<Map<String, double>> weights(String key) async {
    final out = <String, double>{};
    await _pages(key, '/v1/body_measurements', 'body_measurements', (m) {
      final kg = m['weight_kg'], date = '${m['date']}';
      if (kg is num && kg > 0 && RegExp(r'^\d{4}-\d\d-\d\d$').hasMatch(date)) out[date] = kg.toDouble();
    });
    return out;
  }
}
