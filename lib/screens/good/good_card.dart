import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/good_thing.dart';
import '../../providers/good_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui.dart';
import 'good_screen.dart';

const goodTint = Color(0xFFFFE6EC);

/// One small nice thing, offered every day whatever else happened. It never
/// says it wasn't done.
class GoodCard extends StatelessWidget {
  final bool link; // to the whole page
  const GoodCard({super.key, this.link = true});

  @override
  Widget build(BuildContext context) {
    final good = context.watch<GoodProvider>();
    final today = good.today, idea = good.suggestion;
    void open() => Navigator.push(context, MaterialPageRoute(builder: (_) => const GoodScreen()));
    return AppCard(
      margin: const EdgeInsets.fromLTRB(kGutter, 12, kGutter, 0),
      color: goodTint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(today == null ? 'Something good, just because' : 'Something good today',
                style: AppTheme.strong(14, AppTheme.readable(AppTheme.pink)))),
              if (link) Pressable(
                onTap: open,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text('See all', style: AppTheme.strong(14))),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (today != null) ...[
            Row(
              children: [
                Text(today.thing.icon, style: const TextStyle(fontSize: 30)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(today.thing.title, style: AppTheme.headline(20)),
                      const SizedBox(height: 2),
                      Text(switch (today.lift) {
                        Lift.lot => 'That one helped. Worth remembering.',
                        Lift.bit => 'A bit is good. A bit adds up.',
                        Lift.no => 'Not this one, then. Good to know, and you still tried.',
                      }, style: AppTheme.body(15)),
                    ],
                  ),
                ),
              ],
            ),
          ] else ...[
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Row(
                key: ValueKey(idea.id),
                children: [
                  Text(idea.icon, style: const TextStyle(fontSize: 34)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(idea.title, style: AppTheme.headline(20)),
                        if (idea.hint.isNotEmpty) Text(idea.hint, style: AppTheme.body(15)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: PrimaryButton('I did this', onTap: () => askLift(context, idea))),
                const SizedBox(width: 10),
                Expanded(child: PrimaryButton('Another', color: Colors.white, textColor: AppTheme.textPrimary, onTap: () {
                  HapticFeedback.selectionClick();
                  good.another();
                })),
              ],
            ),
            Center(
              child: TextButton(
                onPressed: () => askLift(context, null),
                child: Text('I did something else', style: AppTheme.strong(15))),
            ),
          ],
        ],
      ),
    );
  }
}

/// Did it help? With [thing] null, first asks what it was.
Future<void> askLift(BuildContext context, GoodThing? thing) => showModalBottomSheet(
  context: context, isScrollControlled: true, showDragHandle: true, backgroundColor: AppTheme.surface,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 24), child: _LiftSheet(thing: thing))),
  ));

class _LiftSheet extends StatefulWidget {
  final GoodThing? thing;
  const _LiftSheet({required this.thing});

  @override
  State<_LiftSheet> createState() => _LiftSheetState();
}

class _LiftSheetState extends State<_LiftSheet> {
  final _what = TextEditingController();
  bool _missing = false;

  @override
  void dispose() {
    _what.dispose();
    super.dispose();
  }

  void _pick(Lift lift) {
    final good = context.read<GoodProvider>(), thing = widget.thing;
    if (thing == null && _what.text.trim().isEmpty) return setState(() => _missing = true);
    HapticFeedback.lightImpact();
    thing == null ? good.triedOwn(_what.text, lift) : good.tried(thing, lift);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final thing = widget.thing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (thing == null) ...[
          Text('What was it?', style: AppTheme.headline(26)),
          const SizedBox(height: 12),
          TextField(
            controller: _what, autofocus: true, textCapitalization: TextCapitalization.sentences,
            style: AppTheme.strong(17),
            decoration: InputDecoration(
              hintText: 'Bought a comic, sat in the sun…', hintStyle: AppTheme.body(16, AppTheme.textMuted),
              errorText: _missing ? 'A word or two is enough.' : null,
              filled: true, fillColor: AppTheme.background,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)),
          ),
          const SizedBox(height: 20),
        ] else
          Text('${thing.icon}  ${thing.title}', style: AppTheme.strong(17, AppTheme.textMuted)),
        const SizedBox(height: 4),
        Text('Did it help?', style: AppTheme.headline(26)),
        const SizedBox(height: 14),
        for (final l in Lift.values.reversed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PrimaryButton.soft(l.label, tone: AppTheme.pink, onTap: () => _pick(l))),
        Text('No right answer. This is only how you find out what works for you.',
          textAlign: TextAlign.center, style: AppTheme.body(14.5, AppTheme.textMuted)),
      ],
    );
  }
}
