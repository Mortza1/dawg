import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/workout.dart';
import '../../providers/app_provider.dart';
import '../../providers/gym_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dawg_mascot.dart';
import '../../widgets/ui.dart';
import 'session_card.dart';

/// Shown once when a new session comes in from Hevy.
class ReportScreen extends StatefulWidget {
  final Workout workout;
  const ReportScreen({super.key, required this.workout});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _confetti = GlobalKey<ConfettiState>();
  late final int _bests;

  @override
  void initState() {
    super.initState();
    _bests = context.read<GymProvider>().lifts.bestsIn(widget.workout).length;
    if (_bests > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _confetti.currentState?.fire());
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final gym = context.watch<GymProvider>();
    return Scaffold(
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(0, MediaQuery.paddingOf(context).top + 20, 0, 16),
                  children: [
                    Center(child: DawgMascot(size: 190, proud: _bests > 0, beret: AppTheme.kit(app.currentRank.primaryColor))),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(switch (_bests) {
                            0 => 'Session logged',
                            1 => 'New personal best',
                            _ => '$_bests new personal bests',
                          }, style: AppTheme.headline(30)),
                          Text('${widget.workout.title}, ${whenWas(widget.workout.day, gym.today)}',
                            style: AppTheme.strong(16, AppTheme.textMuted)),
                          const SizedBox(height: 18),
                          SessionDetails(workout: widget.workout, lifts: gym.lifts),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(kGutter, 8, kGutter, 16),
                  child: PrimaryButton('Good work', onTap: () => Navigator.pop(context)),
                ),
              ),
            ],
          ),
          Positioned.fill(child: Confetti(key: _confetti)),
        ],
      ),
    );
  }
}
