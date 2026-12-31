import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/good_thing.dart';
import '../../models/plan.dart';
import '../../models/rank_system.dart';
import '../../providers/app_provider.dart';
import '../../providers/good_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui.dart';
import '../gym/session_card.dart' show whenWas;
import 'good_card.dart';

/// What lifts you, found out by trying, and treats to look forward to.
class GoodScreen extends StatelessWidget {
  const GoodScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final good = context.watch<GoodProvider>();
    final records = good.records, helped = records.where((r) => r.helped > 0).toList();
    final kind = good.bestKind;
    return Scaffold(
      appBar: AppBar(title: const Text('Good things')),
      body: ListView(
        padding: const EdgeInsets.only(top: 0, bottom: 40),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(kGutter + 4, 4, kGutter + 4, 0),
            child: Text('No XP and no streak. You don\'t have to earn these.', style: AppTheme.body(16, AppTheme.textMuted)),
          ),
          if (good.littleHelps) const _Support(),
          const GoodCard(link: false),
          if (good.today != null)
            Center(
              child: TextButton(
                onPressed: () => askLift(context, null),
                child: Text('Add another from today', style: AppTheme.strong(15)))),
          const SectionTitle('What lifts you'),
          AppCard(
            child: helped.isEmpty
                ? Text(records.isEmpty
                    ? 'Nothing here yet. Try a few things and your own list builds itself.'
                    : 'Nothing has yet. That happens when you\'re low, and it isn\'t a verdict on you.',
                    style: AppTheme.body(16, AppTheme.textMuted))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (i, r) in helped.take(10).indexed)
                        Padding(
                          padding: EdgeInsets.only(top: i == 0 ? 0 : 14),
                          child: Row(
                            children: [
                              SizedBox(width: 38, child: Text(r.thing.icon, style: const TextStyle(fontSize: 23))),
                              Expanded(child: Text(r.thing.title, style: AppTheme.strong(16))),
                              const SizedBox(width: 10),
                              Text('${r.helped} of ${r.times}', style: AppTheme.strong(14, AppTheme.textMuted)),
                            ],
                          ),
                        ),
                      if (kind != null) ...[
                        const SizedBox(height: 16),
                        Text('So far, ${kind.label.toLowerCase()} helps you most.', style: AppTheme.strong(15.5)),
                      ],
                    ],
                  ),
          ),
          const SectionTitle('Treats to look forward to'),
          for (final t in good.treats) _TreatCard(treat: t),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (good.treats.isEmpty) ...[
                  Text('Something bigger you\'d really like: trainers, a nice dinner, a day trip. You pick it, and when it opens.',
                    style: AppTheme.body(16)),
                  const SizedBox(height: 14),
                ],
                PrimaryButton('Add a treat', onTap: () => _addTreat(context)),
              ],
            ),
          ),
          if (good.log.isNotEmpty) ...[
            const SectionTitle('Lately'),
            AppCard(
              padding: const EdgeInsets.fromLTRB(18, 10, 8, 10),
              child: Column(
                children: [
                  for (final e in good.log.take(12))
                    Row(
                      children: [
                        SizedBox(width: 36, child: Text(e.thing.icon, style: const TextStyle(fontSize: 20))),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e.thing.title, style: AppTheme.strong(15)),
                                Text('${e.lift.label}, ${whenWas(e.at, context.read<AppProvider>().today)}',
                                  style: AppTheme.body(14, AppTheme.textMuted)),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove ${e.thing.title}', onPressed: () => good.removeEntry(e),
                          icon: const Icon(Icons.close_rounded, size: 19, color: AppTheme.textMuted)),
                      ],
                    ),
                ],
              ),
            ),
          ],
          if (!good.littleHelps) const _Support(quiet: true),
        ],
      ),
    );
  }

  void _addTreat(BuildContext context) => showModalBottomSheet(
    context: context, isScrollControlled: true, showDragHandle: true, backgroundColor: AppTheme.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: const SafeArea(child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 4, 24, 24), child: _TreatSheet())),
    ));
}

/// Where to go when it's more than a flat day.
class _Support extends StatelessWidget {
  final bool quiet;
  const _Support({this.quiet = false});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: EdgeInsets.fromLTRB(kGutter, quiet ? 28 : 12, kGutter, 0),
      color: AppTheme.tint(AppTheme.blue, 0.14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(quiet ? 'If it\'s more than a flat day' : 'Not much has helped lately', style: AppTheme.headline(19)),
          const SizedBox(height: 6),
          Text(
            quiet
                ? 'If it\'s been most days for a couple of weeks, talk to your GP. It\'s a normal thing to go in for.'
                : 'When nothing lands, that\'s usually being low, not you doing it wrong. Your GP can help with this, and it\'s worth ringing them this week.',
            style: AppTheme.body(15.5)),
          const SizedBox(height: 12),
          for (final (who, number, hours) in const [
            ('Breathing Space', '0800 83 85 87', 'Evenings and weekends, free'),
            ('Samaritans', '116 123', 'Any time, free'),
            ('NHS 24', '111', 'Mental health hub, any time'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(who, style: AppTheme.strong(15.5)),
                        Text(hours, style: AppTheme.body(14, AppTheme.textMuted)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  SelectableText(number, style: AppTheme.headline(18)),
                ],
              ),
            ),
          Text('In danger right now: 999.', style: AppTheme.strong(15)),
        ],
      ),
    );
  }
}

class _TreatCard extends StatelessWidget {
  final Treat treat;
  const _TreatCard({required this.treat});

  @override
  Widget build(BuildContext context) {
    final good = context.watch<GoodProvider>(), t = treat;
    final open = good.isOpen(t);
    final (have, need) = good.progress(t);
    return AppCard(
      margin: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 10),
      color: open && !t.enjoyed ? const Color(0xFFFFF0BF) : AppTheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.enjoyed ? '✅' : open ? '🎁' : '🔒', style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.title, style: AppTheme.headline(19)),
                    Text(t.enjoyed ? 'Enjoyed. Good.' : open ? 'It\'s yours. Go and get it.' : good.gateText(t),
                      style: AppTheme.body(15, AppTheme.textMuted)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Remove ${t.title}', onPressed: () => good.removeTreat(t),
                icon: const Icon(Icons.close_rounded, size: 19, color: AppTheme.textMuted)),
            ],
          ),
          if (!open) ...[
            const SizedBox(height: 12),
            SoftBar(value: have / need, color: AppTheme.gold),
          ] else if (!t.enjoyed) ...[
            const SizedBox(height: 14),
            PrimaryButton('I had it', onTap: () => good.enjoyed(t)),
          ],
        ],
      ),
    );
  }
}

class _TreatSheet extends StatefulWidget {
  const _TreatSheet();

  @override
  State<_TreatSheet> createState() => _TreatSheetState();
}

class _TreatSheetState extends State<_TreatSheet> {
  final _what = TextEditingController();
  int _choice = 0;
  bool _missing = false;

  @override
  void dispose() {
    _what.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final next = RankSystem.getNextRank(app.totalXP), month = app.plan.month;
    final gates = [
      (TreatGate.days, 5, 'After 5 solid days'),
      (TreatGate.days, 15, 'After 15 solid days'),
      if (app.plan.project?.steps.isNotEmpty ?? false) (TreatGate.month, month, 'When ${monthNames[month - 1]} is done'),
      if (next != null) (TreatGate.rank, next.level, 'When I make ${AppTheme.sentence(next.title)}'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('What would you love?', style: AppTheme.headline(26)),
        const SizedBox(height: 12),
        TextField(
          controller: _what, autofocus: true, textCapitalization: TextCapitalization.sentences,
          style: AppTheme.strong(17),
          decoration: InputDecoration(
            hintText: 'New trainers, a day in Edinburgh…', hintStyle: AppTheme.body(16, AppTheme.textMuted),
            errorText: _missing ? 'Write what it is first.' : null,
            filled: true, fillColor: AppTheme.background,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)),
        ),
        const SizedBox(height: 18),
        Text('When does it open?', style: AppTheme.strong(16)),
        const SizedBox(height: 4),
        for (final (i, g) in gates.indexed)
          Semantics(
            selected: i == _choice,
            child: Pressable(
              onTap: () => setState(() => _choice = i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    CheckDot(done: i == _choice, color: AppTheme.textPrimary, size: 24),
                    const SizedBox(width: 12),
                    Expanded(child: Text(g.$3, style: AppTheme.body(16))),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 14),
        PrimaryButton('Add it', onTap: () {
          if (_what.text.trim().isEmpty) return setState(() => _missing = true);
          final g = gates[_choice];
          context.read<GoodProvider>().addTreat(_what.text, g.$1, g.$2);
          Navigator.pop(context);
        }),
      ],
    );
  }
}
