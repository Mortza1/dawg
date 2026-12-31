import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../services/plan_file.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dawg_mascot.dart';
import '../../widgets/ui.dart';

void say(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(
    content: Text(text, style: AppTheme.strong(15, Colors.white)),
    backgroundColor: AppTheme.textPrimary, behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))));

/// Checks [text] and offers to load it. True once it's in use.
Future<bool> checkImport(BuildContext context, String text) async {
  final result = PlanFile.import(context.read<AppProvider>().fullPlan, text);
  ScaffoldMessenger.of(context).removeCurrentSnackBar(); // it would cover the buttons
  final applied = await Navigator.push<bool>(
    context, MaterialPageRoute(builder: (_) => ImportScreen(result: result)));
  if (applied == true && context.mounted) say(context, 'Plan updated. It\'s live everywhere.');
  return applied == true;
}

Future<bool> pasteImport(BuildContext context) async {
  final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
  if (!context.mounted) return false;
  if (text.trim().isNotEmpty) return checkImport(context, text);
  say(context, 'Nothing is copied yet. Copy the AI\'s answer first.');
  return false;
}

/// What an import would do, or what's wrong with it. Pops true once applied.
class ImportScreen extends StatelessWidget {
  final PlanImport result;
  const ImportScreen({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final p = context.read<AppProvider>();
    final plan = result.plan;
    final changed = plan != null && result.changes.isNotEmpty;
    final (title, body) = plan == null
        ? ('That one won\'t load', 'Nothing was changed. Send these back to your AI and ask it to fix them.')
        : changed
            ? ('Ready to load', 'Nothing is saved until you say so. Your ticks, XP and streak stay.')
            : ('Nothing new in there', 'This is the same as the plan you already have.');
    return Scaffold(
      appBar: AppBar(title: const Text('Check the import')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(kGutter, 4, kGutter, 20),
              children: [
                Row(
                  children: [
                    DawgMascot(size: 96, proud: changed, energy: plan == null || changed ? 1 : 0,
                        beret: AppTheme.kit(p.currentRank.primaryColor)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: AppTheme.headline(26)),
                          const SizedBox(height: 4),
                          Text(body, style: AppTheme.body(15, AppTheme.textMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                for (final (i, e) in result.errors.indexed) _line(i, Icons.close_rounded, const Color(0xFFE5484D), e),
                for (final (i, e) in result.changes.indexed)
                  _line(i,
                    e.startsWith('Adds') ? Icons.add_rounded : e.startsWith('Removes') ? Icons.remove_rounded : Icons.edit_rounded,
                    e.startsWith('Adds') ? AppTheme.green : e.startsWith('Removes') ? const Color(0xFFE5484D) : AppTheme.blue, e),
                if (result.notes.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
                    child: Text('Worth a look', style: AppTheme.headline(20)),
                  ),
                  for (final (i, n) in result.notes.indexed) _line(i, Icons.priority_high_rounded, AppTheme.gold, n),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(kGutter, 8, kGutter, 16),
              child: changed
                  ? Row(
                      children: [
                        Expanded(child: PrimaryButton.soft('Cancel', onTap: () => Navigator.pop(context))),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: PrimaryButton('Load it', onTap: () {
                            HapticFeedback.mediumImpact();
                            p.usePlan(plan);
                            Navigator.pop(context, true);
                          }),
                        ),
                      ],
                    )
                  : plan == null
                      ? PrimaryButton('Copy the problems', onTap: () async {
                          await Clipboard.setData(ClipboardData(text:
                              'My app refused that JSON. Fix these and send the full file again:\n- ${result.errors.join('\n- ')}'));
                          if (context.mounted) Navigator.pop(context);
                        })
                      : PrimaryButton('Back', onTap: () => Navigator.pop(context)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _line(int i, IconData icon, Color color, String text) => Entrance(
    order: i,
    child: AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26, height: 26,
            decoration: BoxDecoration(color: AppTheme.tint(color, 0.2), shape: BoxShape.circle),
            child: Icon(icon, size: 17, color: AppTheme.readable(color)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(text, style: AppTheme.strong(15)),
          )),
        ],
      ),
    ),
  );
}
