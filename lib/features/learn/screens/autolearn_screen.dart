import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';
import '../data/learn_options.dart';
import '../widgets/learn_home.dart';
import '../widgets/message_bubble.dart';
import '../widgets/quiz_topic_sheet.dart';
import 'quiz_screen.dart';
import 'scan_screen.dart';

/// AutoLearn: ask anything about STEM, cars, batteries, sustainability and
/// careers, take a quiz, or scan a car with the camera. Answers adapt to the
/// learner's age band and language.
class AutoLearnScreen extends StatefulWidget {
  const AutoLearnScreen({super.key, this.role});

  /// Mechanics get technical detail from the scanner; drivers get plain words.
  final UserRole? role;

  @override
  State<AutoLearnScreen> createState() => _AutoLearnScreenState();
}

class _AutoLearnScreenState extends State<AutoLearnScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <LearnMessage>[];
  String _level = kDefaultLearnLevel;
  String _language = kLearnLanguages.first;
  String? _topic;
  bool _sending = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    try {
      final history = await backend.learnHistory();
      if (!mounted) return;
      setState(() => _messages.addAll(history));
      _scrollToEnd();
    } catch (_) {
      // Start with an empty conversation.
    } finally {
      if (mounted) setState(() => _loaded = true);
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  Future<void> _send([String? text]) async {
    final message = (text ?? _input.text).trim();
    if (message.isEmpty || _sending) return;
    FocusScope.of(context).unfocus();
    _input.clear();
    setState(() {
      _messages.add(LearnMessage(role: 'user', content: message, createdAt: DateTime.now()));
      _sending = true;
    });
    _scrollToEnd();
    try {
      final reply = await backend.askAutoLearn(message: message, level: _level, language: _language, topic: _topic);
      if (!mounted) return;
      setState(() => _messages.add(LearnMessage(role: 'assistant', content: reply, createdAt: DateTime.now())));
    } catch (e) {
      if (!mounted) return;
      // Put the question back so nothing typed is lost.
      setState(() => _messages.removeLast());
      _input.text = message;
      showError(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToEnd();
    }
  }

  void _askTopic(LearnTopic t) {
    _topic = t.title;
    _send(t.question);
  }

  Future<void> _startOver() async {
    final ok = await confirmAction(
      context,
      title: 'Start over?',
      message: 'This clears your AutoLearn conversation.',
      confirmLabel: 'Clear',
      cancelLabel: 'Keep it',
    );
    if (!ok) return;
    try {
      await backend.clearLearnHistory();
      if (mounted) setState(_messages.clear);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  /// Opens the scanner. If the learner taps "Ask AutoLearn about this" on the
  /// result, the question comes back here and is sent as a normal message.
  Future<void> _openScan() async {
    final followUp = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ScanScreen(language: _language, forMechanic: widget.role == UserRole.mechanic),
      ),
    );
    if (followUp != null && mounted) _send(followUp);
  }

  Future<void> _openQuiz([String? topic]) async {
    final chosen = topic ?? await showQuizTopicSheet(context);
    if (chosen == null || !mounted) return;
    final followUp = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => QuizScreen(topic: chosen, level: _level, language: _language)),
    );
    if (followUp != null && mounted) _send(followUp);
  }

  @override
  Widget build(BuildContext context) {
    final started = _messages.isNotEmpty;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: !_loaded
            ? const LoadingBlock()
            : started
                ? _chat()
                : LearnHome(
                    controller: _input,
                    sending: _sending,
                    level: _level,
                    language: _language,
                    onLevel: (v) => setState(() => _level = v),
                    onLanguage: (v) => setState(() => _language = v),
                    onSend: _send,
                    onScan: _openScan,
                    onQuiz: _openQuiz,
                    onTopic: _askTopic,
                  ),
      ),
    );
  }

  Widget _chat() {
    final lastIsReply = !_sending && _messages.isNotEmpty && !_messages.last.fromUser;
    return Column(
      children: [
        PageTitle(
          'AutoLearn',
          actions: [
            IconButton(tooltip: 'Scan your car', onPressed: _openScan, icon: const Icon(Icons.center_focus_strong_rounded)),
            IconButton(tooltip: 'New chat', onPressed: _startOver, icon: const Icon(Icons.add_comment_outlined)),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.page, 0, AppSpace.page, AppSpace.sm),
          child: Row(
            children: [
              OptionPill<String>(
                icon: Icons.person_outline_rounded,
                label: levelLabel(_level),
                value: _level,
                options: [for (final (v, l) in kLearnLevels) (v, l)],
                onSelected: (v) => setState(() => _level = v),
              ),
              const SizedBox(width: AppSpace.sm),
              OptionPill<String>(
                icon: Icons.translate_rounded,
                label: _language == 'Nigerian Pidgin' ? 'Pidgin' : _language,
                value: _language,
                options: [for (final l in kLearnLanguages) (l, l)],
                onSelected: (v) => setState(() => _language = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(AppSpace.page, AppSpace.md, AppSpace.page, AppSpace.md),
            itemCount: _messages.length + (_sending || lastIsReply ? 1 : 0),
            itemBuilder: (_, i) {
              if (i < _messages.length) return MessageBubble(message: _messages[i]);
              if (_sending) return const TypingBubble();
              return _FollowUps(
                onQuiz: () => _openQuiz(_lastQuestion()),
                onScan: _openScan,
              );
            },
          ),
        ),
        _Composer(controller: _input, sending: _sending, onSend: _send),
      ],
    );
  }

  /// A short topic for "Quiz me on this", taken from the latest question.
  String _lastQuestion() {
    final q = _messages.lastWhere((m) => m.fromUser, orElse: () => _messages.last).content.trim();
    return q.length > 60 ? q.substring(0, 60) : q;
  }
}

/// Suggestions under the latest answer.
class _FollowUps extends StatelessWidget {
  const _FollowUps({required this.onQuiz, required this.onScan});

  final VoidCallback onQuiz;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    Widget chip(IconData icon, String label, VoidCallback onTap) => ActionChip(
          avatar: Icon(icon, size: 17, color: AppColors.ink),
          label: Text(label),
          onPressed: onTap,
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.line),
          shape: const StadiumBorder(),
        );
    return Padding(
      padding: const EdgeInsets.only(left: 42, bottom: AppSpace.md),
      child: Wrap(
        spacing: AppSpace.sm,
        runSpacing: AppSpace.sm,
        children: [
          chip(Icons.quiz_rounded, 'Quiz me on this', onQuiz),
          chip(Icons.center_focus_strong_rounded, 'Scan my car', onScan),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({required this.controller, required this.sending, required this.onSend});

  final TextEditingController controller;
  final bool sending;
  final void Function([String? text]) onSend;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.md, AppSpace.sm, AppSpace.sm, AppSpace.sm),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 1500,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  decoration: const InputDecoration(
                    hintText: 'Ask a follow-up…',
                    counterText: '',
                    fillColor: AppColors.canvas,
                    isDense: true,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                onPressed: sending ? null : () => onSend(),
                style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                icon: const Icon(Icons.arrow_upward_rounded),
                tooltip: 'Send',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
