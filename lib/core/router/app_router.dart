import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../presentation/budgets/budget_detail_screen.dart';
import '../../presentation/budgets/budget_form_screen.dart';
import '../../presentation/budgets/budgets_list_screen.dart';
import '../../presentation/clients/client_detail_screen.dart';
import '../../presentation/clients/client_form_screen.dart';
import '../../presentation/clients/clients_list_screen.dart';
import '../../presentation/home/home_shell.dart';
import '../../presentation/onboarding/onboarding_screen.dart';
import '../../presentation/settings/settings_screen.dart';
import '../providers.dart';

class AppRoutes {
  AppRoutes._();

  static const String onboarding = '/onboarding';
  static const String budgets = '/budgets';
  static const String budgetNew = '/budgets/new';
  static String budgetDetail(String id) => '/budgets/$id';
  static String budgetEdit(String id) => '/budgets/$id/edit';
  static const String clients = '/clients';
  static const String clientNew = '/clients/new';
  static String clientDetail(String id) => '/clients/$id';
  static String clientEdit(String id) => '/clients/$id/edit';
  static const String settings = '/settings';
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellBudgetsKey = GlobalKey<NavigatorState>();
final _shellClientsKey = GlobalKey<NavigatorState>();
final _shellSettingsKey = GlobalKey<NavigatorState>();

final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.budgets,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final userId = ref.read(currentUserIdProvider);
      final path = state.matchedLocation;
      if (userId == null && path != AppRoutes.onboarding) {
        return AppRoutes.onboarding;
      }
      if (userId != null && path == AppRoutes.onboarding) {
        return AppRoutes.budgets;
      }
      return null;
    },
    refreshListenable: _ProviderListenable(ref, currentUserIdProvider),
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, __) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            HomeShell(shell: navigationShell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _shellBudgetsKey,
            routes: [
              GoRoute(
                path: AppRoutes.budgets,
                builder: (_, __) => const BudgetsListScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (_, __) => const BudgetFormScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (_, state) =>
                        BudgetDetailScreen(budgetId: state.pathParameters['id']!),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (_, state) => BudgetFormScreen(
                          budgetId: state.pathParameters['id'],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellClientsKey,
            routes: [
              GoRoute(
                path: AppRoutes.clients,
                builder: (_, __) => const ClientsListScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (_, __) => const ClientFormScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (_, state) =>
                        ClientDetailScreen(clientId: state.pathParameters['id']!),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (_, state) => ClientFormScreen(
                          clientId: state.pathParameters['id'],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellSettingsKey,
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (_, __) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _ProviderListenable extends ChangeNotifier {
  _ProviderListenable(Ref ref, ProviderListenable<String?> provider) {
    _sub = ref.listen<String?>(provider, (_, __) {
      notifyListeners();
    });
  }

  late final ProviderSubscription<String?> _sub;

  @override
  void dispose() {
    _sub.close();
    super.dispose();
  }
}
