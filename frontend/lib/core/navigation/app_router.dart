import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'page_transitions.dart';
import '../../features/authentication/auth/presentation/pages/login_page.dart';
import '../../features/authentication/auth/presentation/pages/signup_page.dart';
import '../../features/authentication/auth/presentation/pages/forgot_password_page.dart';
import '../../features/authentication/auth/presentation/pages/reset_password_page.dart';
import '../../features/authentication/auth/presentation/pages/verify_email_page.dart';
import '../../features/authentication/auth/presentation/pages/verify_reset_code_page.dart';
import '../../features/authentication/presentation/onboarding_flow.dart'; // FIXED: Add onboarding import
import '../../features/authentication/presentation/splash_screen.dart';
import '../../features/admin_dashboard/presentation/screens/admin_dashboard_screen.dart';
import '../../features/admin_dashboard/presentation/screens/content_management_screen.dart';
import '../../features/admin_dashboard/presentation/screens/user_management_screen.dart';
import '../../features/admin_dashboard/presentation/screens/peer_network_screen.dart';
import '../../features/admin_dashboard/presentation/screens/analytics_screen.dart';
import '../../features/admin_dashboard/presentation/screens/moderation_screen.dart';
import '../../features/admin_dashboard/presentation/screens/watch_parties_screen.dart';
import '../../features/admin_dashboard/presentation/screens/subtitles_localization_screen.dart';
import '../../features/admin_dashboard/presentation/screens/system_settings_screen.dart';
import '../../features/admin_dashboard/presentation/screens/logs_audits_screen.dart';
import '../../features/admin_dashboard/presentation/screens/persistent_peer_logs_screen.dart';
import '../../features/admin_dashboard/presentation/screens/system_status_screen.dart';
import '../../features/admin_dashboard/presentation/screens/upload_video_screen_with_progress.dart';
import '../../features/admin_dashboard/presentation/screens/campus_trends_admin_screen.dart';
import '../../features/user_dashboard/presentation/screens/user_dashboard_screen.dart';

class AppRouter {
  static const String authentication = '/';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';
  static const String verifyEmail = '/verify-email';
  static const String verifyResetCode = '/verify-reset-code';
  static const String onboarding = '/onboarding'; // FIXED: Add onboarding route
  static const String dashboard = '/dashboard';
  static const String userDashboard = '/user-dashboard';
  static const String contentManagement = '/content-management';
  static const String userManagement = '/user-management';
  static const String peerNetwork = '/peer-network';
  static const String analytics = '/analytics';
  static const String moderation = '/moderation';
  static const String watchParties = '/watch-parties';
  static const String subtitlesLocalization = '/subtitles-localization';
  static const String systemSettings = '/system-settings';
  static const String logsAudits = '/logs-audits';
  static const String persistentPeerLogs = '/persistent-peer-logs';
  static const String systemStatus = '/system-status';
  static const String uploadVideo = '/upload-video';
  static const String campusTrends = '/campus-trends';

  static final GoRouter router = GoRouter(
    initialLocation: '/', // Start with root path
    debugLogDiagnostics: true,
    routes: [
      GoRoute(
        path: '/',
        name: 'root',
        pageBuilder: (context, state) =>
            TransitionType.fade.buildPage(const SplashScreen(), state),
      ),
      GoRoute(
        path: login,
        name: 'login',
        pageBuilder: (context, state) =>
            TransitionType.slideFade.buildPage(const LoginPage(), state),
      ),
      GoRoute(
        path: signup,
        name: 'signup',
        pageBuilder: (context, state) =>
            TransitionType.slideFade.buildPage(const SignupPage(), state),
      ),
      GoRoute(
        path: forgotPassword,
        name: 'forgot-password',
        pageBuilder: (context, state) =>
            TransitionType.slideUp.buildPage(const ForgotPasswordPage(), state),
      ),
      GoRoute(
        path: resetPassword,
        name: 'reset-password',
        pageBuilder: (context, state) {
          final args = state.extra as Map<String, String>? ?? const {};
          final email = args['email'] ?? '';
          return TransitionType.slide.buildPage(
            ResetPasswordPage(email: email),
            state,
          );
        },
      ),
      GoRoute(
        path: verifyEmail,
        name: 'verify-email',
        pageBuilder: (context, state) {
          // Handle extra data passed from signup
          final extra = state.extra as Map<String, dynamic>? ?? const {};
          return TransitionType.scale.buildPage(
            VerifyEmailPage(email: extra['email'] as String?),
            state,
          );
        },
      ),
      GoRoute(
        path: verifyResetCode,
        name: 'verify-reset-code',
        pageBuilder: (context, state) {
          final args = state.extra as Map<String, String>? ?? const {};
          final email = args['email'] ?? '';
          return TransitionType.slide.buildPage(
            VerifyResetCodePage(email: email),
            state,
          );
        },
      ),
      GoRoute(
        path: onboarding,
        name: 'onboarding',
        pageBuilder: (context, state) =>
            TransitionType.slideFade.buildPage(const OnboardingFlow(), state),
      ),
      GoRoute(
        path: dashboard,
        name: 'dashboard',
        pageBuilder: (context, state) => TransitionType.slideFade.buildPage(
          const AdminDashboardScreen(),
          state,
          duration: const Duration(milliseconds: 400),
        ),
      ),
      GoRoute(
        path: userDashboard,
        name: 'user-dashboard',
        pageBuilder: (context, state) => TransitionType.slideFade.buildPage(
          const UserDashboardScreen(),
          state,
          duration: const Duration(milliseconds: 400),
        ),
      ),
      GoRoute(
        path: contentManagement,
        name: 'content-management',
        pageBuilder: (context, state) => TransitionType.slide.buildPage(
          const ContentManagementScreen(),
          state,
        ),
      ),
      GoRoute(
        path: userManagement,
        name: 'user-management',
        pageBuilder: (context, state) =>
            TransitionType.slide.buildPage(const UserManagementScreen(), state),
      ),
      GoRoute(
        path: peerNetwork,
        name: 'peer-network',
        pageBuilder: (context, state) =>
            TransitionType.slide.buildPage(const PeerNetworkScreen(), state),
      ),
      GoRoute(
        path: analytics,
        name: 'analytics',
        pageBuilder: (context, state) =>
            TransitionType.slide.buildPage(const AnalyticsScreen(), state),
      ),
      GoRoute(
        path: moderation,
        name: 'moderation',
        pageBuilder: (context, state) =>
            TransitionType.slide.buildPage(const ModerationScreen(), state),
      ),
      GoRoute(
        path: watchParties,
        name: 'watch-parties',
        pageBuilder: (context, state) =>
            TransitionType.slide.buildPage(const WatchPartiesScreen(), state),
      ),
      GoRoute(
        path: subtitlesLocalization,
        name: 'subtitles-localization',
        pageBuilder: (context, state) => TransitionType.slide.buildPage(
          const SubtitlesLocalizationScreen(),
          state,
        ),
      ),
      GoRoute(
        path: systemSettings,
        name: 'system-settings',
        pageBuilder: (context, state) =>
            TransitionType.fade.buildPage(const SystemSettingsScreen(), state),
      ),
      GoRoute(
        path: logsAudits,
        name: 'logs-audits',
        pageBuilder: (context, state) =>
            TransitionType.slide.buildPage(const LogsAuditsScreen(), state),
      ),
      GoRoute(
        path: persistentPeerLogs,
        name: 'persistent-peer-logs',
        pageBuilder: (context, state) => TransitionType.slide.buildPage(
          const PersistentPeerLogsScreen(),
          state,
        ),
      ),
      GoRoute(
        path: systemStatus,
        name: 'system-status',
        pageBuilder: (context, state) =>
            TransitionType.slide.buildPage(const SystemStatusScreen(), state),
      ),
      GoRoute(
        path: uploadVideo,
        name: 'upload-video',
        pageBuilder: (context, state) => TransitionType.slideFade.buildPage(
          const UploadVideoScreenWithProgress(),
          state,
        ),
      ),
      GoRoute(
        path: campusTrends,
        name: 'campus-trends',
        pageBuilder: (context, state) =>
            TransitionType.slide.buildPage(const CampusTrendsAdminScreen(), state),
      ),
    ],
    errorBuilder: (context, state) {
      // Log error for debugging
      debugPrint('Router Error: ${state.error}');
      debugPrint('Router Location: ${state.uri}');
      return Scaffold(
        backgroundColor: AppTheme.surfaceColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: AppTheme.errorColor),
              const SizedBox(height: 16),
              Text(
                'Page not found',
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 8),
              Text(
                'The page you are looking for does not exist.',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppTheme.textTertiary),
              ),
              const SizedBox(height: 8),
              Text(
                'Error: ${state.error}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppTheme.errorColor),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => context.go(dashboard),
                child: const Text('Go to Dashboard'),
              ),
            ],
          ),
        ),
      );
    },
  );
}
