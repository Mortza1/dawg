import 'dart:convert';
import 'dart:io';
import 'package:dawg/models/plan.dart';
import 'package:dawg/services/plan_reader.dart';

/// The plan the app ships with.
Plan originalPlan() {
  final reader = PlanReader();
  final plan = reader.read(jsonDecode(File('assets/plan.json').readAsStringSync()));
  if (plan == null || reader.notes.isNotEmpty) throw StateError('${reader.errors} ${reader.notes}');
  return plan;
}
