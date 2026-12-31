import 'dart:convert';
import 'dart:io';
import 'package:dawg/models/plan.dart';
import 'package:dawg/services/plan_reader.dart';

/// A plan that never changes, for testing how the app behaves. It has no month
/// projects. Rewriting the real plan shouldn't break these tests.
Plan originalPlan() => _read('test/data/plan.json');

/// The plan the app ships with.
Plan shippedPlan() => _read('assets/plan.json');

Plan _read(String path) {
  final reader = PlanReader();
  final plan = reader.read(jsonDecode(File(path).readAsStringSync()));
  if (plan == null || reader.notes.isNotEmpty) throw StateError('${reader.errors} ${reader.notes}');
  return plan;
}
