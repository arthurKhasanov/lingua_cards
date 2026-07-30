import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/di/injection.dart';
import 'package:lingua_cards/features/home/presentation/controller/bloc/statistics/statistics_bloc.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/home_content.dart';

/// Route entry point: dependency injection and the starting event, nothing else.
@RoutePage()
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<StatisticsBloc>(
      create: (_) => getIt<StatisticsBloc>()..add(const StatisticsStarted()),
      child: const HomeContent(),
    );
  }
}
