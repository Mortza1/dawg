import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/plan.dart';
import '../../providers/app_provider.dart';
import '../../services/plan_file.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui.dart';
import 'import_screen.dart';

/// Say what a month is about, take the prompt to an AI, bring the tasks back.
class BuildMonthScreen extends StatefulWidget {
  final int month;
  const BuildMonthScreen({super.key, required this.month});

  @override
  State<BuildMonthScreen> createState() => _BuildMonthScreenState();
}

class _BuildMonthScreenState extends State<BuildMonthScreen> {
  late final _topic = TextEditingController(
      text: context.read<AppProvider>().fullPlan.month(widget.month).focus);

  @override
  void dispose() {
    _topic.dispose();
    super.dispose();
  }

  Future<void> _copy() async {
    if (_topic.text.trim().isEmpty) return say(context, 'Write what the month is about first.');
    FocusManager.instance.primaryFocus?.unfocus();
    final plan = context.read<AppProvider>().fullPlan;
    await Clipboard.setData(ClipboardData(text: PlanFile.buildPrompt(plan, widget.month, _topic.text)));
    HapticFeedback.lightImpact();
    if (mounted) say(context, 'Copied. Paste it into your AI and send.');
  }

  Future<void> _paste() async {
    if (await pasteImport(context) && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final name = monthNames[widget.month - 1];
    Widget step(int n, String title, List<Widget> children) => AppCard(
      margin: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(width: 28, child: Text('$n', style: AppTheme.headline(24, AppTheme.accent))),
              Expanded(child: Text(title, style: AppTheme.headline(20))),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text('Build $name')),
      body: ListView(
        padding: const EdgeInsets.only(top: 6, bottom: 40),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(kGutter + 4, 0, kGutter + 4, 16),
            child: Text(
              'An AI turns one topic into about 20 small tasks, week by week, plus a few habits that only run in $name. Your everyday routine stays as it is.',
              style: AppTheme.body(16, AppTheme.textMuted)),
          ),
          step(1, 'What is $name about?', [
            TextField(
              controller: _topic, minLines: 2, maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              style: AppTheme.body(16),
              decoration: InputDecoration(
                hintText: 'Personal hygiene. I know nothing about skincare, my budget is £60…',
                hintStyle: AppTheme.body(16, AppTheme.textMuted), hintMaxLines: 3,
                filled: true, fillColor: AppTheme.background,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 8),
            Text('The more you say about your situation, the better the tasks fit.',
              style: AppTheme.body(14, AppTheme.textMuted)),
          ]),
          step(2, 'Take it to your AI', [PrimaryButton('Copy the prompt', onTap: _copy)]),
          step(3, 'Bring the answer back', [
            PrimaryButton('Paste the answer', onTap: _paste),
            const SizedBox(height: 8),
            Text('You see every change before it\'s saved.', style: AppTheme.body(14, AppTheme.textMuted)),
          ]),
        ],
      ),
    );
  }
}
