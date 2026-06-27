import 'package:flutter/material.dart';

import 'core/services/auth_service.dart';
import 'core/services/export_service.dart';
import 'core/services/finance_service.dart';
import 'core/services/local_store.dart';
import 'ui/screens/home_shell.dart';
import 'ui/screens/welcome_screen.dart';
import 'ui/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = LocalStore();
  await store.init();
  final authService = AuthService(store);
  final financeService = FinanceService(store, authService);
  await authService.init();
  await financeService.init();

  runApp(
    FinanceFlowApp(
      authService: authService,
      financeService: financeService,
      exportService: ExportService(),
    ),
  );
}

class FinanceFlowApp extends StatelessWidget {
  final AuthService authService;
  final FinanceService financeService;
  final ExportService exportService;

  const FinanceFlowApp({
    super.key,
    required this.authService,
    required this.financeService,
    required this.exportService,
  });

  @override
  Widget build(BuildContext context) {
    return _ServicesScope(
      authService: authService,
      financeService: financeService,
      exportService: exportService,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'FinanceFlow',
        theme: AppTheme.light(),
        home: AnimatedBuilder(
          animation: Listenable.merge([authService, financeService]),
          builder: (context, _) {
            if (!authService.isLoggedIn) {
              return const WelcomeScreen();
            }
            if (!financeService.hasCompletedProfile) {
              return const WelcomeScreen(forceSetup: true);
            }
            return const HomeShell();
          },
        ),
      ),
    );
  }
}

class _ServicesScope extends InheritedWidget {
  final AuthService authService;
  final FinanceService financeService;
  final ExportService exportService;

  const _ServicesScope({
    required this.authService,
    required this.financeService,
    required this.exportService,
    required super.child,
  });

  static AuthService auth(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ServicesScope>()!.authService;

  static FinanceService finance(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_ServicesScope>()!
      .financeService;

  static ExportService exports(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_ServicesScope>()!
      .exportService;

  @override
  bool updateShouldNotify(_ServicesScope oldWidget) => false;
}

extension ServiceAccess on BuildContext {
  AuthService get auth => _ServicesScope.auth(this);
  FinanceService get finance => _ServicesScope.finance(this);
  ExportService get exports => _ServicesScope.exports(this);
}
