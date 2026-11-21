import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../models/user_context_config.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';

class DevSettingsScreen extends StatefulWidget {
  const DevSettingsScreen({super.key});

  @override
  State<DevSettingsScreen> createState() => _DevSettingsScreenState();
}

class _DevSettingsScreenState extends State<DevSettingsScreen> {
  late final TextEditingController _situation;
  late final TextEditingController _physical;
  late final TextEditingController _habitsToBreak;
  late final TextEditingController _currentFocus;
  late final TextEditingController _socialContext;
  late final TextEditingController _interests;
  late final TextEditingController _extra;

  bool _saving = false;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    final cfg = context.read<AppProvider>().userContextConfig;
    _situation = TextEditingController(text: cfg.situation);
    _physical = TextEditingController(text: cfg.physical);
    _habitsToBreak = TextEditingController(text: cfg.habitsToBreak);
    _currentFocus = TextEditingController(text: cfg.currentFocus);
    _socialContext = TextEditingController(text: cfg.socialContext);
    _interests = TextEditingController(text: cfg.interests);
    _extra = TextEditingController(text: cfg.extra);

    for (final c in [_situation, _physical, _habitsToBreak, _currentFocus, _socialContext, _interests, _extra]) {
      c.addListener(() => setState(() => _dirty = true));
    }
  }

  @override
  void dispose() {
    for (final c in [_situation, _physical, _habitsToBreak, _currentFocus, _socialContext, _interests, _extra]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final config = UserContextConfig(
      situation: _situation.text.trim(),
      physical: _physical.text.trim(),
      habitsToBreak: _habitsToBreak.text.trim(),
      currentFocus: _currentFocus.text.trim(),
      socialContext: _socialContext.text.trim(),
      interests: _interests.text.trim(),
      extra: _extra.text.trim(),
    );
    await context.read<AppProvider>().saveUserContextConfig(config);
    if (mounted) {
      setState(() {
        _saving = false;
        _dirty = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.surfaceElevated,
          content: Text(
            'CONTEXT UPDATED — CHALLENGES REGENERATING',
            style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 11, letterSpacing: 1.5),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _resetToDefaults() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        title: Text('RESET TO DEFAULTS', style: AppTheme.hud(13)),
        content: Text(
          'This will overwrite all fields with the built-in defaults. Continue?',
          style: AppTheme.body(14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('CANCEL', style: AppTheme.label(13)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('RESET', style: GoogleFonts.orbitron(color: AppTheme.accentRed, fontSize: 13)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final d = UserContextConfig.defaults;
      _situation.text = d.situation;
      _physical.text = d.physical;
      _habitsToBreak.text = d.habitsToBreak;
      _currentFocus.text = d.currentFocus;
      _socialContext.text = d.socialContext;
      _interests.text = d.interests;
      _extra.text = d.extra;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('AI CONTEXT', style: AppTheme.hud(13)),
        actions: [
          TextButton(
            onPressed: _resetToDefaults,
            child: Text('RESET', style: AppTheme.label(12)),
          ),
        ],
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            children: [
              _sectionHeader('SITUATION', AppTheme.accentBlue,
                  'Who you are and what chapter of life you\'re in right now'),
              _field(_situation, 'e.g. Got internship, housing sorted, interviewing at Google...', minLines: 4),

              _sectionHeader('PHYSICAL', AppTheme.accent,
                  'Body goals, constraints, what to avoid suggesting'),
              _field(_physical, 'e.g. 55kg, gaining weight, home workouts only, no gym...', minLines: 3),

              _sectionHeader('HABITS TO BREAK', AppTheme.accentRed,
                  'Patterns to replace — AI uses these to suggest better alternatives'),
              _field(_habitsToBreak, 'e.g. Instagram reels for hours, using phone as escape...', minLines: 4),

              _sectionHeader('CURRENT FOCUS', AppTheme.neonGreen,
                  'What matters most right now — this drives daily challenge generation'),
              _field(_currentFocus, 'e.g. Google interview prep, LeetCode, system design...', minLines: 4),

              _sectionHeader('SOCIAL / CITY CONTEXT', AppTheme.accentBlue,
                  'Social situation and local spots — shapes outdoor and social challenges'),
              _field(_socialContext, 'e.g. Edinburgh, solo activities fine, Meadows, libraries...', minLines: 3),

              _sectionHeader('BACKGROUND & INTERESTS', AppTheme.accentGlow,
                  'Personality, faith, hobbies — used for tone and motivation style'),
              _field(_interests, 'e.g. Anime fan, Shia Muslim, won Microsoft hackathon...', minLines: 3),

              _sectionHeader('EXTRA NOTES', AppTheme.textSecondary,
                  'Anything else — deadlines, one-off context, things to avoid'),
              _field(_extra, 'Optional — leave blank if nothing to add', minLines: 2),

              const SizedBox(height: 8),
              _previewCard(),
            ],
          ),
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: _saveBar(),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String label, Color color, String hint) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 3, height: 14, color: color),
              const SizedBox(width: 8),
              Text(label, style: GoogleFonts.orbitron(color: color, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2)),
            ],
          ),
          const SizedBox(height: 4),
          Text(hint, style: AppTheme.label(11).copyWith(color: AppTheme.textSecondary, letterSpacing: 0.5)),
        ],
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String hint, {int minLines = 3}) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: TextField(
        controller: ctrl,
        minLines: minLines,
        maxLines: null,
        style: GoogleFonts.rajdhani(color: AppTheme.textPrimary, fontSize: 14, height: 1.6),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.rajdhani(color: AppTheme.textDim, fontSize: 13),
          contentPadding: const EdgeInsets.all(12),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _previewCard() {
    return GestureDetector(
      onTap: () {
        showModalBottomSheet(
          context: context,
          backgroundColor: AppTheme.surface,
          isScrollControlled: true,
          builder: (_) => DraggableScrollableSheet(
            initialChildSize: 0.7,
            maxChildSize: 0.95,
            minChildSize: 0.4,
            expand: false,
            builder: (_, scrollCtrl) => Column(
              children: [
                const SizedBox(height: 12),
                Container(width: 40, height: 3, decoration: BoxDecoration(color: AppTheme.textDim, borderRadius: BorderRadius.circular(2))),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('PROMPT PREVIEW', style: AppTheme.hud(12)),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    child: Text(
                      UserContextConfig(
                        situation: _situation.text,
                        physical: _physical.text,
                        habitsToBreak: _habitsToBreak.text,
                        currentFocus: _currentFocus.text,
                        socialContext: _socialContext.text,
                        interests: _interests.text,
                        extra: _extra.text,
                      ).buildPrompt(),
                      style: GoogleFonts.sourceCodePro(color: AppTheme.textSecondary, fontSize: 12, height: 1.7),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.cardBorder),
        ),
        child: Row(
          children: [
            const Icon(Icons.preview_rounded, color: AppTheme.textSecondary, size: 16),
            const SizedBox(width: 10),
            Text('PREVIEW FULL PROMPT', style: AppTheme.label(12)),
            const Spacer(),
            const Icon(Icons.chevron_right, color: AppTheme.textDim, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _saveBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      decoration: BoxDecoration(
        color: AppTheme.background,
        border: Border(top: BorderSide(color: AppTheme.cardBorder)),
      ),
      child: GestureDetector(
        onTap: _saving ? null : _save,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 52,
          decoration: BoxDecoration(
            color: _dirty ? AppTheme.accent : AppTheme.surfaceVariant,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _dirty ? AppTheme.accent : AppTheme.cardBorder),
          ),
          child: Center(
            child: _saving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Text(
                    _dirty ? 'SAVE & REGENERATE' : 'NO CHANGES',
                    style: GoogleFonts.orbitron(
                      color: _dirty ? Colors.white : AppTheme.textDim,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
