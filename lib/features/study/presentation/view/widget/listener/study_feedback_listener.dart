import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/feedback/alert_emoji.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/feedback/answer_alert.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/feedback/learned_confetti.dart';

/// Turns one side effect into one plate and, when allowed, into fireworks.
///
/// A listener in its own file rather than a callback buried in the composition:
/// this is the single place where a domain fact becomes something the user sees.
class StudyFeedbackListener extends StatefulWidget {
  const StudyFeedbackListener({
    required this.alertHost,
    required this.confetti,
    required this.child,
    super.key,
  });

  final GlobalKey<AnswerAlertHostState> alertHost;
  final GlobalKey<LearnedConfettiState> confetti;
  final Widget child;

  @override
  State<StudyFeedbackListener> createState() => _StudyFeedbackListenerState();
}

class _StudyFeedbackListenerState extends State<StudyFeedbackListener> {
  StreamSubscription<StudySideEffect>? _subscription;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _subscription ??= context.read<StudyBloc>().effects.listen(_onEffect);
  }

  void _onEffect(StudySideEffect effect) {
    if (effect is! StudyAnswerFeedbackEffect || !mounted) {
      return;
    }

    // One effect, one plate. The learned word enriches it instead of raising a
    // second one on top (rule 8).
    widget.alertHost.currentState?.show(
      AnswerAlert(
        emoji: AlertEmoji.forAnswer(isCorrect: effect.isCorrect),
        learnedLabel: effect.learnedWord == null
            ? null
            : context.l10n.studyWordLearned,
      ),
    );

    if (effect.withConfetti) {
      widget.confetti.currentState?.fire();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
