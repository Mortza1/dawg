import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';

/// Latest logged number, how it's moved since the first one, and a log button.
class MetricCard extends StatelessWidget {
  final String id;
  final String title;
  final String unit; // '£' goes in front, anything else behind
  final String goal;

  const MetricCard({
    super.key, required this.id, required this.title, required this.unit, required this.goal,
  });

  String _format(double v) => unit == '£'
      ? '£${NumberFormat('#,##0').format(v)}'
      : '${NumberFormat('0.#').format(v)} $unit';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final points = provider.metric(id);
    String since = goal;
    if (points.length > 1) {
      final change = points.last.value - points.first.value;
      final from = DateFormat('d MMM').format(DateTime.parse(points.first.dateKey));
      since = '${change < 0 ? '−' : '+'}${_format(change.abs())} since $from. $goal';
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.cardBorderActive),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.orbitron(
                    color: AppTheme.textMuted, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(points.isEmpty ? 'Not logged yet' : _format(points.last.value),
                  style: AppTheme.headline(points.isEmpty ? 16 : 24)),
                const SizedBox(height: 4),
                Text(since, style: AppTheme.body(13).copyWith(color: AppTheme.textMuted, height: 1.3)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton(
            onPressed: () => showDialog(
              context: context,
              builder: (_) => _LogDialog(
                title: title, unit: unit,
                onSave: (v) => provider.logMetric(id, v),
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.accent,
              side: BorderSide(color: AppTheme.accent.withOpacity(0.5)),
            ),
            child: const Text('LOG'),
          ),
        ],
      ),
    );
  }
}

class _LogDialog extends StatefulWidget {
  final String title;
  final String unit;
  final void Function(double) onSave;
  const _LogDialog({required this.title, required this.unit, required this.onSave});

  @override
  State<_LogDialog> createState() => _LogDialogState();
}

class _LogDialogState extends State<_LogDialog> {
  final _ctrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() {
    final v = double.tryParse(_ctrl.text.replaceAll(RegExp('[£, ]'), ''));
    if (v == null || !v.isFinite || v < 0) {
      setState(() => _error = 'Enter a number, like ${widget.unit == '£' ? '7500' : '61.5'}');
      return;
    }
    widget.onSave(v);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.surfaceElevated,
      title: Text('LOG ${widget.title}', style: AppTheme.hud(13)),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: AppTheme.body(18),
        decoration: InputDecoration(suffixText: widget.unit, errorText: _error),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
        TextButton(onPressed: _save, child: const Text('SAVE')),
      ],
    );
  }
}
