import 'dart:convert';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/plan.dart';
import '../../providers/app_provider.dart';
import '../../services/plan_file.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui.dart';
import 'import_screen.dart';

enum _Part {
  year('Year'), month('Month'), routine('Routine'), book('Book');

  final String label;
  const _Part(this.label);
}

/// Take the plan out as JSON, bring a changed one back.
class PlanScreen extends StatefulWidget {
  final int month;
  final bool monthOnly;
  const PlanScreen({super.key, required this.month, this.monthOnly = false});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  late _Part _part = widget.monthOnly ? _Part.month : _Part.year;
  late int _month = widget.month;

  String _json(Plan p) => switch (_part) {
    _Part.year => PlanFile.year(p),
    _Part.month => PlanFile.month(p, _month),
    _Part.routine => PlanFile.routine(p),
    _Part.book => PlanFile.book(p),
  };

  String _fileName(Plan p) => switch (_part) {
    _Part.year => 'dawg-${p.year}.json',
    _Part.month => 'dawg-${p.year}-${'$_month'.padLeft(2, '0')}-${monthNames[_month - 1].toLowerCase()}.json',
    _Part.routine => 'dawg-routine.json',
    _Part.book => 'dawg-book.json',
  };

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text, style: AppTheme.strong(15, Colors.white)),
      backgroundColor: AppTheme.textPrimary, behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))));

  Future<void> _copy(String text, String said) async {
    await Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.lightImpact();
    if (mounted) _say(said);
  }

  Future<void> _share(Plan p) async {
    try {
      final name = _fileName(p);
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(utf8.encode(_json(p)), mimeType: 'application/json', name: name)],
        fileNameOverrides: [name],
      ));
    } catch (_) {
      if (mounted) _say('Couldn\'t share the file. Copying works too.');
    }
  }

  Future<void> _paste() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
    if (!mounted) return;
    text.trim().isEmpty ? _say('Nothing is copied yet. Copy the AI\'s answer first.') : _check(text);
  }

  Future<void> _openFile() async {
    try {
      final file = await openFile();
      if (file == null) return;
      final text = utf8.decode(await file.readAsBytes());
      if (mounted) _check(text);
    } catch (_) {
      if (mounted) _say('Couldn\'t read that file as text.');
    }
  }

  Future<void> _check(String text) async {
    final result = PlanFile.import(context.read<AppProvider>().fullPlan, text);
    ScaffoldMessenger.of(context).removeCurrentSnackBar(); // it would cover the buttons
    final applied = await Navigator.push<bool>(
      context, MaterialPageRoute(builder: (_) => ImportScreen(result: result)));
    if (applied == true && mounted) _say('Plan updated. It\'s live everywhere.');
  }

  Future<void> _confirm(String title, String body, String yes, Future<void> Function() act) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text(title, style: AppTheme.headline(24)),
        content: Text(body, style: AppTheme.body(16)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(yes)),
        ],
      ),
    );
    if (ok != true) return;
    await act();
    if (mounted) _say('Done.');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final plan = p.fullPlan;
    return Scaffold(
      appBar: AppBar(title: const Text('Your plan')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(kGutter + 4, 4, kGutter + 4, 0),
            child: Text(
              'Copy the plan, tell any AI what to change, then paste its answer back here. The whole app updates.',
              style: AppTheme.body(16, AppTheme.textMuted)),
          ),
          const SectionTitle('1. Export'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: [
                    for (final part in _Part.values)
                      _Pick(part.label, selected: part == _part, onTap: () => setState(() => _part = part)),
                  ],
                ),
                Expandable(
                  open: _part == _Part.month,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        spacing: 6, runSpacing: 6,
                        children: [
                          for (var m = 1; m <= 12; m++)
                            _Pick(monthNames[m - 1].substring(0, 3), selected: m == _month,
                                tone: AppTheme.hex(plan.month(m).arc.color), onTap: () => setState(() => _month = m)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(switch (_part) {
                  _Part.year => 'Everything: daily routine, week, twelve months, the board and the Book of Self.',
                  _Part.month => '${monthNames[_month - 1]}\'s arc, focus, missions and side quest, plus the routine as it is that month. Changes stay in that month.',
                  _Part.book => 'The Book of Self: its pages, chapters, quests and goals.',
                  _Part.routine => 'Everything you tick, and the shape of each weekday. Changes apply all year.',
                }, style: AppTheme.body(15)),
                const SizedBox(height: 16),
                PrimaryButton('Copy for AI', onTap: () => _copy(
                    PlanFile.prompt(_json(plan)), 'Copied with instructions. Paste it into your AI and say what to change.')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: PrimaryButton.soft('Copy JSON', tone: AppTheme.blue,
                        onTap: () => _copy(_json(plan), 'JSON copied.'))),
                    const SizedBox(width: 10),
                    Expanded(child: PrimaryButton.soft('Share file', tone: AppTheme.blue, onTap: () => _share(plan))),
                  ],
                ),
              ],
            ),
          ),
          const SectionTitle('2. Import'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Any of the exports works. You see what changes before anything is saved.', style: AppTheme.body(15)),
                const SizedBox(height: 16),
                PrimaryButton('Paste the answer', onTap: _paste),
                const SizedBox(height: 10),
                PrimaryButton.soft('Open a file', tone: AppTheme.blue, onTap: _openFile),
              ],
            ),
          ),
          if (p.canUndoImport || !p.planIsOriginal) ...[
            const SectionTitle('Changed your mind?'),
            AppCard(
              child: Column(
                children: [
                  if (p.canUndoImport)
                    PrimaryButton.soft('Undo the last change', onTap: () => _confirm(
                      'Undo the last change?', 'The plan goes back to how it was before it. Your ticks and XP stay.',
                      'Undo', p.undoImport)),
                  if (p.canUndoImport && !p.planIsOriginal) const SizedBox(height: 10),
                  if (!p.planIsOriginal)
                    PrimaryButton.soft('Go back to the original plan', onTap: () => _confirm(
                      'Use the original plan?', 'This replaces everything you imported. Your ticks and XP stay.',
                      'Use original', p.restoreOriginalPlan)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Pick extends StatelessWidget {
  final String label;
  final bool selected;
  final Color tone;
  final VoidCallback onTap;
  const _Pick(this.label, {required this.selected, required this.onTap, this.tone = AppTheme.accent});

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: Pressable(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppTheme.textPrimary : AppTheme.tint(tone, 0.16), borderRadius: BorderRadius.circular(14)),
        child: Text(label, style: AppTheme.strong(15, selected ? Colors.white : AppTheme.textPrimary)),
      ),
    ),
  );
}
