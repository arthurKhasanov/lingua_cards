import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/di/injection.dart';
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart';
import 'package:lingua_cards/features/study/presentation/view/widget/study_content.dart';

/// Route entry point: dependency injection and the starting event.
@RoutePage()
class StudyPage extends StatelessWidget {
  const StudyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<StudyBloc>(
      create: (_) => getIt<StudyBloc>()..add(const StudyStarted()),
      child: const StudyContent(),
    );
  }
}
