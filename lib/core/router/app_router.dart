import 'package:auto_route/auto_route.dart';
import 'package:injectable/injectable.dart';
import 'package:lingua_cards/core/router/app_router.gr.dart';

/// Two routes, no tabs: home and study (`architecture.md` §9).
///
/// The custom deck transition — the stack lifting and continuing into the round
/// card through a `Hero` — is not declared here. It belongs to the task that
/// builds the deck, because it needs the widget it grows out of. Until then the
/// default transition applies, which is also the documented degradation if the
/// animation turns out to cost more than the time left.
@AutoRouterConfig()
@lazySingleton
class AppRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => <AutoRoute>[
    AutoRoute(page: HomeRoute.page, initial: true),
    AutoRoute(page: StudyRoute.page),
  ];
}
