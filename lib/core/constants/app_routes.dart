/// Rute navigasi GoRouter untuk seluruh layar ReFind.
class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String myReports = '/my-reports';
  static const String createReport = '/create-report';
  static const String editReport = '/edit-report';
  static const String itemDetail = '/item/:id';
  static const String reviewClaim = '/review-claim/:id';
  static const String profile = '/profile';
  static const String admin = '/admin';

  static String itemDetailPath(String id) => '/item/$id';
  static String reviewClaimPath(String id) => '/review-claim/$id';
}
