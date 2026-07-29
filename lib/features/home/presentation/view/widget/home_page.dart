import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

// TODO(feature home): replace with the real screen — three numbers plus the
// animated deck. Filled in by the first task of lib/features/home/TASKS.md.
// Exists now only because slice 01 has to be launchable to be verified.
@RoutePage()
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Home')));
  }
}
