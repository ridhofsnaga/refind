import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'models/report_model.dart';
import 'providers/admin_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/claim_provider.dart';
import 'providers/my_reports_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/report_provider.dart';
import 'screens/admin/admin_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/claim/review_claim_screen.dart';
import 'screens/detail/item_detail_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/home/main_shell.dart';
import 'screens/my_reports/my_reports_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/report/create_report_screen.dart';
import 'screens/report/edit_report_screen.dart';
import 'screens/splash/splash_screen.dart';

/// Root widget ReFind dengan MultiProvider, ThemeData, dan GoRouter + route guard.
class ReFindApp extends StatefulWidget {
  const ReFindApp({super.key});

  @override
  State<ReFindApp> createState() => _ReFindAppState();
}

class _ReFindAppState extends State<ReFindApp> {
  late final AuthProvider _authProvider;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authProvider = AuthProvider();
    _router = _createRouter(_authProvider);
  }

  @override
  void dispose() {
    _authProvider.dispose();
    _router.dispose();
    super.dispose();
  }

  GoRouter _createRouter(AuthProvider auth) {
    return GoRouter(
      initialLocation: AppRoutes.splash,
      refreshListenable: auth,
      redirect: (context, state) {
        final loc = state.matchedLocation;
        if (!auth.initialized) {
          return loc == AppRoutes.splash ? null : AppRoutes.splash;
        }

        final isAuthScreen = loc == AppRoutes.login ||
            loc == AppRoutes.register ||
            loc == AppRoutes.onboarding ||
            loc == AppRoutes.splash;

        if (!auth.isAuthenticated) {
          return isAuthScreen ? null : AppRoutes.login;
        }

        if (isAuthScreen && loc != AppRoutes.splash) {
          return AppRoutes.home;
        }

        if (loc == AppRoutes.admin && !auth.isAdmin) {
          return AppRoutes.home;
        }

        return null;
      },
      routes: [
        GoRoute(
          path: AppRoutes.splash,
          builder: (_, _) => const SplashScreen(),
        ),
        GoRoute(
          path: AppRoutes.onboarding,
          pageBuilder: (ctx, state) =>
              _fadeSlidePage(state, const OnboardingScreen()),
        ),
        GoRoute(
          path: AppRoutes.login,
          pageBuilder: (ctx, state) =>
              _fadeSlidePage(state, const LoginScreen()),
        ),
        GoRoute(
          path: AppRoutes.register,
          pageBuilder: (ctx, state) =>
              _fadeSlidePage(state, const RegisterScreen()),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return MainShell(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.home,
                  builder: (_, _) => const HomeScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.myReports,
                  builder: (_, _) => const MyReportsScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.profile,
                  builder: (_, _) => const ProfileScreen(),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.createReport,
          pageBuilder: (ctx, state) =>
              _fadeSlidePage(state, const CreateReportScreen()),
        ),
        GoRoute(
          path: AppRoutes.editReport,
          pageBuilder: (ctx, state) {
            final report = state.extra;
            if (report is! ReportModel) {
              return _fadeSlidePage(state, const HomeScreen());
            }
            return _fadeSlidePage(state, EditReportScreen(report: report));
          },
        ),
        GoRoute(
          path: AppRoutes.itemDetail,
          pageBuilder: (ctx, state) {
            final id = state.pathParameters['id'] ?? '';
            return _fadeSlidePage(state, ItemDetailScreen(reportId: id));
          },
        ),
        GoRoute(
          path: AppRoutes.reviewClaim,
          pageBuilder: (ctx, state) {
            final id = state.pathParameters['id'] ?? '';
            return _fadeSlidePage(state, ReviewClaimScreen(claimId: id));
          },
        ),
        GoRoute(
          path: AppRoutes.admin,
          pageBuilder: (ctx, state) =>
              _fadeSlidePage(state, const AdminScreen()),
        ),
      ],
    );
  }

  CustomTransitionPage<void> _fadeSlidePage(
    GoRouterState state,
    Widget child,
  ) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: const Duration(milliseconds: 240),
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final offsetAnim = Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: offsetAnim, child: child),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ChangeNotifierProvider(create: (_) => ReportProvider()),
        ChangeNotifierProvider(create: (_) => ClaimProvider()),
        ChangeNotifierProvider(create: (_) => MyReportsProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(create: (_) => AdminProvider()),
      ],
      child: MaterialApp.router(
        title: 'ReFind',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        routerConfig: _router,
        builder: (context, child) {
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.light,
              statusBarBrightness: Brightness.dark,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarIconBrightness: Brightness.light,
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
