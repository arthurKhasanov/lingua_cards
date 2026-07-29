import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

// TODO(feature study): replace with the real screen — card, pips, streak,
// round result. Filled in by the first task of lib/features/study/TASKS.md.
// Exists now only because slice 01 has to be launchable to be verified.
@RoutePage()
class StudyPage extends StatelessWidget {
  const StudyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Study')));
  }
}
