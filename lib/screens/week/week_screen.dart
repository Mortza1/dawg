import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../data/plan_2027.dart';
import '../../providers/app_provider.dart';
import '../../services/routine_engine.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui.dart';

/// The weekly checklist, one row per habit and one column per day.
class WeekScreen extends StatefulWidget {
  const WeekScreen({super.key});

  @override
  State<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends State<WeekScreen> {
  int _weeksBack = 0;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final anchor = RoutineEngine.addDays(provider.today, -7 * _weeksBack);
    final days = RoutineEngine.weekOf(anchor);
    final rows = RoutineEngine.weekRows(anchor);
    final counted = rows.where((r) => r.target > 0).toList();
    final complete = counted.where((r) => provider.weekCount(anchor, r) >= r.target).length;
    final fmt = DateFormat('d MMM');

    return ListView(
      padding: EdgeInsets.fromLTRB(0, MediaQuery.paddingOf(context).top + 18, 0, 36),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(kGutter + 4, 0, kGutter, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(switch (_weeksBack) { 0 => 'This week', 1 => 'Last week', final n => '$n weeks ago' },
                      style: AppTheme.headline(34)),
                    Text('${fmt.format(days.first)} – ${fmt.format(days.last)}',
                      style: AppTheme.strong(15, AppTheme.textMuted)),
                  ],
                ),
              ),
              _arrow(Icons.chevron_left_rounded, 'Previous week', () => setState(() => _weeksBack++)),
              const SizedBox(width: 8),
              _arrow(Icons.chevron_right_rounded, 'Next week',
                  _weeksBack == 0 ? null : () => setState(() => _weeksBack--)),
            ],
          ),
        ),
        Entrance(
          child: AppCard(
            color: AppTheme.tint(AppTheme.green, 0.18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$complete of ${counted.length} on target', style: AppTheme.headline(22)),
                const SizedBox(height: 12),
                SoftBar(value: counted.isEmpty ? 0 : complete / counted.length,
                    height: 14, color: AppTheme.green, track: Colors.white),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Entrance(
          order: 1,
          child: AppCard(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 8),
            child: Column(
              children: [
                _header(provider, days),
                for (final r in rows) _row(provider, anchor, days, r),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(kGutter + 4, 14, kGutter + 4, 0),
          child: Text('Forgot to tick something? The last ${AppProvider.editableDays} days can still be fixed here.',
            style: AppTheme.body(14.5, AppTheme.textMuted)),
        ),
        const SectionTitle('Three rules'),
        for (final (i, rule) in Plan2027.rules.indexed)
          Entrance(
            order: i + 2,
            child: AppCard(
              margin: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 10),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Text('${i + 1}', style: AppTheme.headline(28, AppTheme.accent)),
                  const SizedBox(width: 16),
                  Expanded(child: Text(rule, style: AppTheme.strong(16))),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _arrow(IconData icon, String tooltip, VoidCallback? onTap) => IconButton.filled(
    tooltip: tooltip, onPressed: onTap, icon: Icon(icon),
    style: IconButton.styleFrom(
      minimumSize: const Size.square(44),
      backgroundColor: AppTheme.surface, foregroundColor: AppTheme.textPrimary,
      disabledBackgroundColor: AppTheme.track, disabledForegroundColor: AppTheme.textDim),
  );

  static const _cellWidth = 28.0;
  static const _countWidth = 34.0;

  Widget _header(AppProvider provider, List<DateTime> days) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          const Expanded(child: SizedBox()),
          for (final d in days)
            SizedBox(
              width: _cellWidth,
              child: Center(
                child: Container(
                  width: 24, height: 24, alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: provider.isSolid(d) ? AppTheme.tint(AppTheme.green, 0.3)
                        : d == provider.today ? AppTheme.textPrimary : null),
                  child: Text(DateFormat('E').format(d)[0], textScaler: TextScaler.noScaling,
                    style: AppTheme.strong(13, provider.isSolid(d) ? AppTheme.textPrimary
                        : d == provider.today ? Colors.white : AppTheme.textMuted)),
                ),
              ),
            ),
          const SizedBox(width: _countWidth),
        ],
      ),
    );
  }

  Widget _row(AppProvider provider, DateTime anchor, List<DateTime> days, WeekRow row) {
    final count = provider.weekCount(anchor, row);
    final met = row.target > 0 && count >= row.target;
    return SizedBox(
      height: 46,
      child: Row(
        children: [
          Text(row.icon, textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 15)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(row.title, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: AppTheme.strong(13).copyWith(height: 1.1)),
          ),
          for (final d in days) _cell(provider, d, row),
          SizedBox(
            width: _countWidth,
            child: Text(row.target == 0 ? '$count' : '$count/${row.target}',
              textAlign: TextAlign.right, textScaler: TextScaler.noScaling,
              style: AppTheme.strong(13, met ? AppTheme.readable(AppTheme.green) : AppTheme.textMuted)),
          ),
        ],
      ),
    );
  }

  Widget _cell(AppProvider provider, DateTime d, WeekRow row) {
    final done = provider.weekCell(d, row);
    final editable = row.tickable && provider.canEdit(d);
    return Semantics(
      label: '${row.title}, ${DateFormat('EEEE').format(d)}',
      checked: done,
      enabled: editable,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: !editable ? null : () {
          HapticFeedback.selectionClick();
          provider.toggle(d, row.id);
        },
        child: SizedBox(
          width: _cellWidth, height: 46,
          child: Center(
            child: CheckDot(
              done: done, size: 21,
              color: row.tickable ? AppTheme.green : const Color(0xFF7FCFAC),
              empty: editable ? const Color(0xFFB4BAD3) : AppTheme.track),
          ),
        ),
      ),
    );
  }
}
