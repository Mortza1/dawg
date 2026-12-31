import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../providers/gym_provider.dart';
import '../../services/hevy_client.dart';
import '../../services/routine_engine.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dawg_mascot.dart';
import '../../widgets/lift_chart.dart';
import '../../widgets/ui.dart';
import 'lift_screen.dart';
import 'routine_screen.dart';
import 'session_card.dart';

/// Training, from Hevy.
class GymScreen extends StatefulWidget {
  const GymScreen({super.key});

  @override
  State<GymScreen> createState() => _GymScreenState();
}

class _GymScreenState extends State<GymScreen> {
  bool _allLifts = false;

  @override
  Widget build(BuildContext context) {
    final gym = context.watch<GymProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Training')),
      body: !gym.connected || gym.problem == HevyProblem.key
          ? _Connect(gym: gym)
          : RefreshIndicator(onRefresh: gym.sync, child: _overview(gym)),
    );
  }

  Widget _overview(GymProvider gym) {
    final lifts = gym.lifts;
    final latest = lifts.workouts.firstOrNull;
    final planned = gym.nextRoutine, plan = gym.weekPlan;
    final next = planned == null ? lifts.nextUp(gym.today) : null;
    final current = lifts.current(gym.today);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: 6, bottom: 40),
      children: [
        if (gym.problem != null) _notice(gym.problem!.text),
        if (latest == null)
          AppCard(
            child: Column(
              children: [
                const DawgMascot(size: 130),
                const SizedBox(height: 14),
                Text(gym.syncing ? 'Fetching your history' : 'No workouts yet', style: AppTheme.headline(24)),
                const SizedBox(height: 6),
                Text(gym.syncing ? 'Only the first time takes a moment.' : 'Log one in Hevy and it shows up here.',
                  textAlign: TextAlign.center, style: AppTheme.body(16, AppTheme.textMuted)),
              ],
            ),
          )
        else ...[
          Entrance(child: _Week(gym: gym)),
          if (planned != null) ...[
            const SectionTitle('Next up'),
            Entrance(order: 1, child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: kGutter),
              child: RoutineCard(routine: planned, gym: gym))),
            const SectionTitle('Your week'),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  for (final r in plan)
                    Pressable(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RoutineScreen(id: r.id))),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                        child: Row(
                          children: [
                            CheckDot(done: gym.doneThisWeek(r)),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(weekdayNames[r.weekday! - 1], style: AppTheme.body(14, AppTheme.textMuted)),
                                  Text(r.name, style: AppTheme.strong(16)),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (next != null) ...[
            const SectionTitle('Next up'),
            Entrance(order: 1, child: AppCard(child: NextUp(workout: next, lifts: lifts, today: gym.today))),
          ],
          SectionTitle('Last session', trailing: whenWas(latest.day, gym.today)),
          Entrance(
            order: 2,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(latest.title, style: AppTheme.headline(22)),
                  const SizedBox(height: 14),
                  SessionDetails(workout: latest, lifts: lifts),
                ],
              ),
            ),
          ),
          if (current.isNotEmpty) ...[
            SectionTitle('Your lifts', trailing: '${current.length}'),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  for (final l in _allLifts ? current : current.take(8))
                    LiftRow(
                      lift: l, today: gym.today, spark: Sparkline(l),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LiftScreen(id: l.id)))),
                  if (current.length > 8)
                    TextButton(
                      onPressed: () => setState(() => _allLifts = !_allLifts),
                      child: Text(_allLifts ? 'Show fewer' : 'Show all ${current.length}')),
                ],
              ),
            ),
          ],
        ],
        const SectionTitle('Hevy'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(gym.account.isEmpty ? 'Connected' : 'Connected as ${gym.account}', style: AppTheme.strong(16)),
              const SizedBox(height: 2),
              Text(
                gym.syncing ? 'Syncing now'
                    : gym.syncedAt == null ? 'Not synced yet'
                    : 'Synced ${DateFormat('d MMM, HH:mm').format(gym.syncedAt!)}. It also syncs whenever you open the app.',
                style: AppTheme.body(15, AppTheme.textMuted)),
              if (plan.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('Start a Hevy routine\'s name with a day, like "Saturday - Legs", and it shows up here on that day.',
                    style: AppTheme.body(15, AppTheme.textMuted)),
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: PrimaryButton(gym.syncing ? 'Syncing' : 'Sync now', onTap: gym.syncing ? null : gym.sync)),
                  const SizedBox(width: 10),
                  Expanded(child: PrimaryButton.soft('Disconnect', onTap: () => _disconnect(gym))),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _notice(String text) => AppCard(
    margin: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 12),
    padding: const EdgeInsets.all(14),
    color: AppTheme.tint(AppTheme.gold, 0.22),
    child: Text(text, style: AppTheme.strong(15)),
  );

  Future<void> _disconnect(GymProvider gym) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text('Disconnect Hevy?', style: AppTheme.headline(24)),
        content: Text('DAWG forgets your key and your lifts. Gym days and XP you already earned stay, and nothing changes in Hevy.',
            style: AppTheme.body(16)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Disconnect')),
        ],
      ),
    );
    if (ok == true) await gym.disconnect();
  }
}

/// Which days were trained this week, and the count for the year.
class _Week extends StatelessWidget {
  final GymProvider gym;
  const _Week({required this.gym});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final days = RoutineEngine.weekOf(gym.today);
    final trained = {for (final w in gym.lifts.inWeek(days.first)) w.day};
    final due = days.where((d) => app.engine.missionsFor(d).any((m) => m.id == 'gym')).length;
    final year = gym.lifts.workouts.where((w) => w.start.year == gym.today.year).length;
    return AppCard(
      color: AppTheme.tint(AppTheme.green, 0.18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            due == 0 ? '${trained.length} this week'
                : trained.length >= due ? 'Week done: ${trained.length} of $due' : '${trained.length} of $due this week',
            style: AppTheme.headline(25)),
          Text('$year ${year == 1 ? 'session' : 'sessions'} in ${gym.today.year}, ${gym.lifts.workouts.length} all time',
            style: AppTheme.body(15.5)),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final d in days)
                Semantics(
                  label: '${DateFormat('EEEE').format(d)}, ${trained.contains(d) ? 'trained' : 'no session'}',
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      Text(DateFormat('E').format(d)[0], style: AppTheme.strong(13,
                          d == gym.today ? AppTheme.textPrimary : AppTheme.textMuted)),
                      const SizedBox(height: 5),
                      CheckDot(done: trained.contains(d), size: 30, empty: Colors.white),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Connect extends StatefulWidget {
  final GymProvider gym;
  const _Connect({required this.gym});

  @override
  State<_Connect> createState() => _ConnectState();
}

class _ConnectState extends State<_Connect> {
  final _key = TextEditingController();

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    if (_key.text.trim().isEmpty || widget.gym.syncing) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (await widget.gym.connect(_key.text)) HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    final gym = widget.gym;
    return ListView(
      padding: const EdgeInsets.only(top: 6, bottom: 40),
      children: [
        AppCard(
          color: AppTheme.tint(AppTheme.accent, 0.18),
          child: Row(
            children: [
              const DawgMascot(size: 104),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Train in Hevy. It counts here.', style: AppTheme.headline(23)),
                    const SizedBox(height: 6),
                    Text('Sessions tick your gym days, on any day of the week, and your lifts show up as charts.',
                      style: AppTheme.body(15)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SectionTitle('Connect Hevy'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, step) in const [
                'In a browser, open hevy.com/settings?developer and log in.',
                'Generate an API key and copy it. This needs Hevy Pro.',
                'Paste it here.',
              ].indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 26, child: Text('${i + 1}', style: AppTheme.headline(18, AppTheme.accent))),
                      Expanded(child: Text(step, style: AppTheme.body(16))),
                    ],
                  ),
                ),
              PrimaryButton.soft('Copy the link', tone: AppTheme.blue, onTap: () async {
                await Clipboard.setData(const ClipboardData(text: 'https://hevy.com/settings?developer'));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link copied. Open it in your browser.')));
                }
              }),
              const SizedBox(height: 16),
              TextField(
                controller: _key,
                obscureText: true, autocorrect: false, enableSuggestions: false,
                style: AppTheme.strong(16),
                onSubmitted: (_) => _connect(),
                decoration: InputDecoration(
                  hintText: 'API key', hintStyle: AppTheme.body(16, AppTheme.textMuted),
                  filled: true, fillColor: AppTheme.background,
                  errorText: gym.problem?.text, errorMaxLines: 3,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              PrimaryButton(gym.syncing ? 'Checking' : 'Connect', onTap: gym.syncing ? null : _connect),
              const SizedBox(height: 12),
              Text('The key is stored encrypted on this phone and only ever sent to Hevy. DAWG reads your workouts and never changes them.',
                style: AppTheme.body(14, AppTheme.textMuted)),
              if (gym.connected)
                TextButton(onPressed: gym.disconnect, child: const Text('Disconnect instead')),
            ],
          ),
        ),
      ],
    );
  }
}
