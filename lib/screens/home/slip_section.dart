import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/slip.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dawg_mascot.dart';
import '../../widgets/ui.dart';

/// Log a slip with what set it off, or start the 10-minute delay instead.
class SlipSection extends StatelessWidget {
  const SlipSection({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final trigger = provider.topTrigger;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kGutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PrimaryButton('Wait ten minutes first',
            color: AppTheme.violet, onTap: () => _openSheet(context, const _DelaySheet())),
          if (trigger != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
              child: Text('Most common trigger this month: ${trigger.toLowerCase()}.', style: AppTheme.strong(15)),
            ),
          const SizedBox(height: 12),
          AppCard(
            margin: EdgeInsets.zero,
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (final s in SlipType.all)
                  _SlipTile(
                    slip: s,
                    count: provider.slipsToday(s.id),
                    onTap: () => _openSheet(context, _TriggerSheet(slip: s)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openSheet(BuildContext context, Widget sheet) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (_) => SafeArea(
        child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(24, 4, 24, 24), child: sheet),
      ),
    );
  }
}

class _SlipTile extends StatelessWidget {
  final SlipType slip;
  final int count;
  final VoidCallback onTap;
  const _SlipTile({required this.slip, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        child: Row(
          children: [
            Text(slip.icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 14),
            Expanded(child: Text(slip.title, style: AppTheme.strong(15.5))),
            if (count > 0)
              Text('$count today', style: AppTheme.strong(14, AppTheme.readable(AppTheme.violet)))
            else
              const Icon(Icons.add_rounded, color: AppTheme.textMuted, size: 21),
          ],
        ),
      ),
    );
  }
}

class _TriggerSheet extends StatefulWidget {
  final SlipType slip;
  const _TriggerSheet({required this.slip});

  @override
  State<_TriggerSheet> createState() => _TriggerSheetState();
}

class _TriggerSheetState extends State<_TriggerSheet> {
  bool _logged = false;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_logged ? 'Logged' : 'What set it off?', style: AppTheme.headline(26)),
        const SizedBox(height: 6),
        Text(_logged ? widget.slip.nextMove : widget.slip.title,
          style: AppTheme.body(16, _logged ? AppTheme.textPrimary : AppTheme.textMuted)),
        const SizedBox(height: 16),
        if (!_logged)
          Wrap(
            spacing: 8, runSpacing: 8,
            children: [
              for (final t in SlipType.triggers)
                ActionChip(
                  label: Text(t, style: AppTheme.strong(16)),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  backgroundColor: AppTheme.tint(AppTheme.violet),
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  onPressed: () {
                    provider.logSlip(widget.slip.id, t);
                    setState(() => _logged = true);
                  },
                ),
            ],
          )
        else
          PrimaryButton('Back to the day', onTap: () => Navigator.pop(context)),
        if (!_logged && provider.slipsToday(widget.slip.id) > 0)
          TextButton(
            onPressed: () {
              provider.undoSlip(widget.slip.id);
              Navigator.pop(context);
            },
            child: Text('Remove the last one', style: AppTheme.strong(15, AppTheme.textMuted)),
          ),
      ],
    );
  }
}

class _DelaySheet extends StatefulWidget {
  const _DelaySheet();

  @override
  State<_DelaySheet> createState() => _DelaySheetState();
}

class _DelaySheetState extends State<_DelaySheet> {
  // Measured against the clock, so locking the phone doesn't stop it.
  final _end = DateTime.now().add(const Duration(minutes: 10));
  late final Timer _timer;
  Duration _left = const Duration(minutes: 10);
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = _end.difference(DateTime.now());
      setState(() => _left = left.isNegative ? Duration.zero : left);
      if (left.isNegative) {
        _timer.cancel();
        _finished = true;
        HapticFeedback.mediumImpact();
        context.read<AppProvider>().urgeDelayed();
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = _left.inMinutes.toString().padLeft(2, '0');
    final s = (_left.inSeconds % 60).toString().padLeft(2, '0');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_finished ? 'You waited it out' : 'Ten minutes. Change what you\'re doing.',
          style: AppTheme.headline(26)),
        const SizedBox(height: 8),
        Text(
          _finished
              ? 'Whatever you do next is a choice, not a reflex.'
              : 'Get up. Shower, walk, make chai, put the phone in another room. Leave this open or lock the screen.',
          style: AppTheme.body(16, AppTheme.textMuted)),
        const SizedBox(height: 20),
        Center(
          child: SizedBox(
            width: 220, height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: _finished ? 1 : 1 - _left.inMilliseconds / 600000,
                    strokeWidth: 14, strokeCap: StrokeCap.round,
                    color: _finished ? AppTheme.green : AppTheme.violet,
                    backgroundColor: AppTheme.track),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DawgMascot(size: 92, happy: _finished),
                    Text('$m:$s', style: AppTheme.headline(38).copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()])),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        _finished
            ? PrimaryButton('Done', onTap: () => Navigator.pop(context))
            : PrimaryButton.soft('Close', onTap: () => Navigator.pop(context)),
      ],
    );
  }
}
