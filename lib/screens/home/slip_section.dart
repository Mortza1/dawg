import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/slip.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';

const _violet = Color(0xFF9D90F5);

/// Log a slip with what set it off, or start the 10-minute delay instead.
class SlipSection extends StatelessWidget {
  const SlipSection({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final trigger = provider.topTrigger;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Button(
            label: 'START 10-MINUTE DELAY',
            color: _violet,
            onTap: () => _openSheet(context, const _DelaySheet()),
          ),
          const SizedBox(height: 10),
          if (trigger != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text('Most common trigger this month: ${trigger.toLowerCase()}.',
                style: GoogleFonts.rajdhani(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          for (final s in SlipType.all)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _SlipTile(
                slip: s,
                count: provider.slipsToday(s.id),
                onTap: () => _openSheet(context, _TriggerSheet(slip: s)),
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
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SafeArea(
        child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 24), child: sheet),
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: count > 0 ? _violet.withOpacity(0.4) : AppTheme.cardBorderActive),
        ),
        child: Row(
          children: [
            Text(slip.icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(slip.title, style: GoogleFonts.rajdhani(
                  color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            if (count > 0)
              Text('$count TODAY', style: GoogleFonts.orbitron(
                  color: _violet, fontSize: 9, fontWeight: FontWeight.w700))
            else
              const Icon(Icons.add_rounded, color: AppTheme.textMuted, size: 18),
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
        Text(_logged ? 'Logged' : 'What set it off?', style: AppTheme.headline(20)),
        const SizedBox(height: 6),
        Text(_logged ? widget.slip.nextMove : widget.slip.title,
          style: AppTheme.body(15).copyWith(color: _logged ? AppTheme.textPrimary : AppTheme.textMuted)),
        const SizedBox(height: 16),
        if (!_logged)
          Wrap(
            spacing: 8, runSpacing: 8,
            children: [
              for (final t in SlipType.triggers)
                ActionChip(
                  label: Text(t, style: GoogleFonts.rajdhani(
                      color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                  backgroundColor: AppTheme.surfaceElevated,
                  side: BorderSide(color: _violet.withOpacity(0.4)),
                  onPressed: () {
                    provider.logSlip(widget.slip.id, t);
                    setState(() => _logged = true);
                  },
                ),
            ],
          )
        else
          _Button(label: 'BACK TO THE DAY', color: _violet, onTap: () => Navigator.pop(context)),
        if (!_logged && provider.slipsToday(widget.slip.id) > 0)
          TextButton(
            onPressed: () {
              provider.undoSlip(widget.slip.id);
              Navigator.pop(context);
            },
            child: Text('Remove the last one', style: AppTheme.body(14).copyWith(color: AppTheme.textMuted)),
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
          style: AppTheme.headline(20)),
        const SizedBox(height: 8),
        Text(
          _finished
              ? 'Whatever you do next is a choice, not a reflex.'
              : 'Get up. Shower, walk, make chai, put the phone in another room. Leave this open or lock the screen.',
          style: AppTheme.body(15).copyWith(color: AppTheme.textMuted)),
        const SizedBox(height: 20),
        Center(child: Text('$m:$s', style: GoogleFonts.orbitron(
            color: _finished ? AppTheme.neonGreen : _violet, fontSize: 44, fontWeight: FontWeight.w800))),
        const SizedBox(height: 20),
        _Button(
          label: _finished ? 'DONE' : 'CLOSE',
          color: _finished ? AppTheme.neonGreen : AppTheme.textMuted,
          onTap: () => Navigator.pop(context),
        ),
      ],
    );
  }
}

class _Button extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _Button({required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: color,
        backgroundColor: color.withOpacity(0.08),
        side: BorderSide(color: color.withOpacity(0.5)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(label, style: GoogleFonts.orbitron(
          color: color, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
    );
  }
}
