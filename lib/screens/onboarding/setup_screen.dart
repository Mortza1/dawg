import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/user_profile.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dawg_mascot.dart';
import '../../widgets/ui.dart';
import '../home_shell.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _nameController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.dawn,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(28, 20, 28, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DawgMascot(size: 140),
                    const SizedBox(height: 16),
                    Text('Name, soldier?', style: AppTheme.headline(36)),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _nameController,
                      autofocus: true,
                      textCapitalization: TextCapitalization.words,
                      style: AppTheme.headline(24),
                      decoration: InputDecoration(
                        hintText: 'Your name',
                        hintStyle: AppTheme.headline(24, AppTheme.textDim),
                        filled: true,
                        fillColor: AppTheme.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.all(20),
                      ),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _finish(),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 12, 28, 24),
              child: PrimaryButton('Report for duty', onTap: _loading ? null : _finish),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _finish() async {
    if (_loading || _nameController.text.trim().isEmpty) return;
    setState(() => _loading = true);
    final profile = UserProfile(
      name: _nameController.text.trim(),
      areas: const [],
      createdAt: DateTime.now(),
    );
    await context.read<AppProvider>().completeOnboarding(profile);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const HomeShell(),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 600),
      ),
      (_) => false,
    );
  }
}
