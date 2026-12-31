import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/good_thing.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dawg_mascot.dart';
import '../../widgets/ui.dart';

/// Shown once when a treat opens.
class TreatScreen extends StatefulWidget {
  final Treat treat;
  final Color beret;
  const TreatScreen({super.key, required this.treat, required this.beret});

  @override
  State<TreatScreen> createState() => _TreatScreenState();
}

class _TreatScreenState extends State<TreatScreen> {
  final _confetti = GlobalKey<ConfettiState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      HapticFeedback.heavyImpact();
      _confetti.currentState?.fire();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFFF0BF),
    body: Stack(
      children: [
        SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(28, 40, 28, 16),
                  children: [
                    Center(child: DawgMascot(size: 210, proud: true, beret: widget.beret)),
                    Container(
                      height: 10,
                      decoration: BoxDecoration(color: AppTheme.textPrimary, borderRadius: BorderRadius.circular(8))),
                    const SizedBox(height: 24),
                    Text('This one\'s yours', textAlign: TextAlign.center, style: AppTheme.strong(18)),
                    const SizedBox(height: 8),
                    Text(widget.treat.title, textAlign: TextAlign.center, style: AppTheme.headline(38)),
                    const SizedBox(height: 12),
                    Text('That\'s an order. Put a day on it now, before you talk yourself out of it.',
                      textAlign: TextAlign.center, style: AppTheme.body(17)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 8, 28, 20),
                child: PrimaryButton('I will', onTap: () => Navigator.pop(context))),
            ],
          ),
        ),
        Positioned.fill(child: Confetti(key: _confetti)),
      ],
    ),
  );
}
