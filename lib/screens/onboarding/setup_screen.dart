import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/user_profile.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../home/home_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _nameController = TextEditingController();
  final Set<String> _selectedAreas = {};
  bool _loading = false;
  int _step = 0; // 0 = name, 1 = areas

  final List<Map<String, String>> _areas = [
    {'id': 'fitness', 'emoji': '💪', 'label': 'Fitness'},
    {'id': 'mindset', 'emoji': '🧠', 'label': 'Mindset'},
    {'id': 'social confidence', 'emoji': '🗣️', 'label': 'Social'},
    {'id': 'productivity', 'emoji': '⚡', 'label': 'Productivity'},
    {'id': 'sleep & recovery', 'emoji': '😴', 'label': 'Sleep'},
    {'id': 'nutrition', 'emoji': '🥗', 'label': 'Nutrition'},
    {'id': 'reading & learning', 'emoji': '📚', 'label': 'Learning'},
    {'id': 'cold exposure', 'emoji': '🧊', 'label': 'Cold Exposure'},
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: _step == 0 ? _buildNameStep() : _buildAreasStep(),
        ),
      ),
    );
  }

  Widget _buildNameStep() {
    return Padding(
      key: const ValueKey('name'),
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 60),
          const Text('What\'s your\nname, warrior?',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 36,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          const Text('This is how we\'ll address you every day.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
          ),
          const SizedBox(height: 48),
          TextField(
            controller: _nameController,
            autofocus: true,
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 24, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              hintText: 'Your name...',
              hintStyle: const TextStyle(color: AppTheme.textSecondary, fontSize: 24),
              filled: true,
              fillColor: AppTheme.surfaceVariant,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(20),
            ),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _goToAreas(),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _goToAreas,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('CONTINUE', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 2)),
            ),
          ),
        ],
      ),
    );
  }

  void _goToAreas() {
    if (_nameController.text.trim().isEmpty) return;
    setState(() => _step = 1);
  }

  Widget _buildAreasStep() {
    return Padding(
      key: const ValueKey('areas'),
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 40),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: 'Hey ${_nameController.text.trim()},\n',
                  style: const TextStyle(color: AppTheme.accent, fontSize: 28, fontWeight: FontWeight.w900),
                ),
                const TextSpan(
                  text: 'What are you\ntraining?',
                  style: TextStyle(color: AppTheme.textPrimary, fontSize: 36, fontWeight: FontWeight.w900, height: 1.2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text('Pick at least 2 areas to focus on.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
          ),
          const SizedBox(height: 32),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.6,
              ),
              itemCount: _areas.length,
              itemBuilder: (context, i) {
                final area = _areas[i];
                final selected = _selectedAreas.contains(area['id']);
                return GestureDetector(
                  onTap: () => setState(() {
                    if (selected) _selectedAreas.remove(area['id']);
                    else _selectedAreas.add(area['id']!);
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: selected ? AppTheme.accent.withOpacity(0.15) : AppTheme.surfaceVariant,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected ? AppTheme.accent : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(area['emoji']!, style: const TextStyle(fontSize: 28)),
                        const SizedBox(height: 6),
                        Text(area['label']!,
                          style: TextStyle(
                            color: selected ? AppTheme.accent : AppTheme.textSecondary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _selectedAreas.length >= 2 ? _finish : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppTheme.surfaceVariant,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: _loading
                  ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                  : const Text("LET'S TRAIN", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 2)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _finish() async {
    setState(() => _loading = true);
    final profile = UserProfile(
      name: _nameController.text.trim(),
      areas: _selectedAreas.toList(),
      createdAt: DateTime.now(),
    );
    await context.read<AppProvider>().completeOnboarding(profile);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 600),
      ),
      (_) => false,
    );
  }
}
