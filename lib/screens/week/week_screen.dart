import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../data/plan_2027.dart';
import '../../providers/app_provider.dart';
import '../../services/routine_engine.dart';
import '../../theme/app_theme.dart';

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

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text('WEEK TRACKER', style: AppTheme.hud(14)),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous week',
                onPressed: () => setState(() => _weeksBack++),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text('$complete/${counted.length} on target', style: AppTheme.headline(20)),
                    Text('${fmt.format(days.first)} – ${fmt.format(days.last)}',
                      style: AppTheme.body(14).copyWith(color: AppTheme.textMuted)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Next week',
                onPressed: _weeksBack == 0 ? null : () => setState(() => _weeksBack--),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _header(provider, days),
          for (final r in rows) _row(provider, anchor, days, r),
          const SizedBox(height: 16),
          Text('Forgot to tick something? The last ${AppProvider.editableDays} days can still be fixed here.',
            style: AppTheme.body(13).copyWith(color: AppTheme.textMuted)),
          const SizedBox(height: 24),
          Text('THE THREE RULES', style: AppTheme.hud(11).copyWith(color: AppTheme.accent)),
          const SizedBox(height: 8),
          for (final (i, rule) in Plan2027.rules.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('${i + 1}.  $rule', style: AppTheme.body(15)),
            ),
        ],
      ),
    );
  }

  Widget _header(AppProvider provider, List<DateTime> days) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          const Expanded(child: SizedBox()),
          for (final d in days)
            SizedBox(
              width: 27,
              child: Text(DateFormat('E').format(d)[0],
                textAlign: TextAlign.center,
                style: GoogleFonts.orbitron(
                  color: d == provider.today
                      ? AppTheme.accent
                      : provider.isSolid(d) ? AppTheme.neonGreen : AppTheme.textMuted,
                  fontSize: 10, fontWeight: FontWeight.w700)),
            ),
          const SizedBox(width: 36),
        ],
      ),
    );
  }

  Widget _row(AppProvider provider, DateTime anchor, List<DateTime> days, WeekRow row) {
    final count = provider.weekCount(anchor, row);
    final met = row.target > 0 && count >= row.target;
    return Container(
      height: 42,
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppTheme.cardBorder))),
      child: Row(
        children: [
          Expanded(
            child: Text('${row.icon} ${row.title}',
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: GoogleFonts.rajdhani(
                color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
          ),
          for (final d in days) _cell(provider, d, row),
          SizedBox(
            width: 36,
            child: Text(row.target == 0 ? '$count' : '$count/${row.target}',
              textAlign: TextAlign.right,
              style: GoogleFonts.orbitron(
                color: met ? AppTheme.neonGreen : AppTheme.textMuted,
                fontSize: 10, fontWeight: FontWeight.w700)),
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
          width: 27, height: 42,
          child: Center(
            child: Container(
              width: 19, height: 19,
              decoration: BoxDecoration(
                color: done ? AppTheme.neonGreen.withOpacity(row.tickable ? 0.85 : 0.35) : Colors.transparent,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: done
                      ? AppTheme.neonGreen
                      : editable ? AppTheme.textSecondary : AppTheme.cardBorderActive),
              ),
              child: done ? const Icon(Icons.check_rounded, size: 13, color: Colors.black) : null,
            ),
          ),
        ),
      ),
    );
  }
}
