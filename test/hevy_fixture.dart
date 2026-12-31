import 'dart:convert';
import 'package:dawg/providers/app_provider.dart';
import 'package:dawg/providers/gym_provider.dart';
import 'package:dawg/services/hevy_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MemoryKeys implements KeyStore {
  String? key;
  MemoryKeys([this.key]);
  @override
  Future<String?> read() async => key;
  @override
  Future<void> write(String? k) async => key = k;
}

/// Stands in for api.hevyapp.com, in the same shapes and with the same paging.
class FakeHevy {
  static const goodKey = 'good-key';
  final workouts = <Map<String, dynamic>>[];
  final events = <Map<String, dynamic>>[];
  final measurements = <Map<String, dynamic>>[];
  final routines = <Map<String, dynamic>>[];
  final requests = <Uri>[];
  int? fail; // status code to answer everything with
  bool offline = false;

  HevyClient get client => HevyClient(MockClient((r) async {
    requests.add(r.url);
    if (offline) throw http.ClientException('no network');
    if (fail != null) return http.Response('<html>', fail!);
    if (r.headers['api-key'] != goodKey) return http.Response('{"error":"no"}', 401);
    http.Response page(String name, List<Map<String, dynamic>> all) {
      final n = int.parse(r.url.queryParameters['page']!), size = int.parse(r.url.queryParameters['pageSize']!);
      if (size > 10) return http.Response('{"error":"pageSize"}', 400);
      final items = all.skip((n - 1) * size).take(size).toList();
      if (items.isEmpty) return http.Response('{"error":"Page not found"}', 404);
      return http.Response(jsonEncode({'page': n, 'page_count': (all.length / size).ceil(), name: items}), 200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    }
    return switch (r.url.path) {
      '/v1/user/info' => http.Response('{"data":{"id":"1","name":"M","url":""}}', 200),
      '/v1/workouts' => page('workouts', workouts),
      '/v1/workouts/events' => page('events', events),
      '/v1/routines' => page('routines', routines),
      '/v1/body_measurements' => page('body_measurements', measurements),
      _ => http.Response('', 404),
    };
  }));

  static Map<String, dynamic> workout(String id, DateTime start, {
    String title = 'Full Body 1', String? routine, double kg = 50, int reps = 8,
  }) => {
    'id': id, 'title': title, 'routine_id': routine, 'description': '',
    'start_time': start.toUtc().toIso8601String(),
    'end_time': start.add(const Duration(minutes: 52)).toUtc().toIso8601String(),
    'exercises': [
      {'index': 0, 'title': 'Bench Press (Barbell)', 'notes': null, 'exercise_template_id': 'BENCH', 'sets': [
        _set('warmup', 20, 15), _set('normal', kg, reps), _set('normal', kg, reps - 2),
      ]},
      {'index': 1, 'title': 'Pull Up', 'exercise_template_id': 'PULL', 'sets': [_set('normal', null, reps)]},
      {'index': 2, 'title': 'Plank', 'exercise_template_id': 'PLANK', 'sets': [_set('normal', null, null, 45)]},
    ],
  };

  static Map<String, dynamic> routine(String id, String title, {int low = 5, int high = 8, double? kg}) => {
    'id': id, 'title': title, 'folder_id': 1, 'updated_at': '2026-12-30T15:33:14.466Z',
    'exercises': [
      {'index': 0, 'title': 'Bench Press (Barbell)', 'notes': 'Keep it controlled.', 'exercise_template_id': 'BENCH',
        'rest_seconds': 150, 'sets': [
          {'index': 0, 'type': 'warmup', 'weight_kg': 20, 'reps': 10},
          for (var i = 0; i < 3; i++)
            {'index': i, 'type': 'normal', 'weight_kg': kg, 'reps': null, 'rep_range': {'start': low, 'end': high}},
        ]},
      {'index': 1, 'title': 'Decline Crunch', 'notes': null, 'exercise_template_id': 'CRUNCH', 'rest_seconds': 0,
        'sets': [{'index': 0, 'type': 'normal', 'weight_kg': null, 'reps': 15}]},
      {'index': 2, 'title': 'Plank', 'exercise_template_id': 'PLANK', 'sets': [_set('normal', null, null, 60)]},
    ],
  };

  static Map<String, dynamic> _set(String type, double? kg, int? reps, [int? seconds]) => {
    'index': 0, 'type': type, 'weight_kg': kg, 'reps': reps, 'distance_meters': null,
    'duration_seconds': seconds, 'rpe': null, 'custom_metric': null,
  };
}

GymProvider gymWith(SharedPreferences prefs, AppProvider app, {FakeHevy? hevy, MemoryKeys? keys, DateTime Function()? clock}) =>
    GymProvider(prefs, app, keys: keys ?? MemoryKeys(), client: (hevy ?? FakeHevy()).client, clock: clock);
