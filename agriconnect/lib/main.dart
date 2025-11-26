import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:flutter_dotenv/flutter_dotenv.dart';
// import 'package:sentry_flutter/sentry_flutter.dart';  // Temporarily disabled for build
import 'core/theme/app_theme.dart';
import 'core/utils/performance_monitor.dart';
import 'core/utils/keyboard_shortcuts.dart';
import 'core/error/error_boundary.dart';
import 'core/services/crash_reporting_service.dart';
import 'core/services/analytics_service.dart';
import 'core/services/session_manager.dart';
import 'core/services/notification_permission_service.dart';
import 'domain/entities/user.dart';
import 'presentation/router/app_router.dart';
import 'application/providers/app_providers.dart';
import 'presentation/widgets/test_mode_banner.dart';
import 'presentation/widgets/network_status_banner.dart';
import 'application/notifiers/auth_notifier.dart';
import 'application/providers/maintenance_provider.dart';
import 'presentation/screens/maintenance/maintenance_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment variables
  await dotenv.load(fileName: '.env');
  
  // Initialize crash reporting (Sentry) - Production only
  if (!kDebugMode) {
    final sentryDsn = dotenv.env['SENTRY_DSN'] ?? '';
    if (sentryDsn.isNotEmpty) {
      await CrashReportingService.initialize(
        dsn: sentryDsn,
        environment: kDebugMode ? 'development' : 'production',
        sampleRate: 1.0,
      );
      print('✅ Crash reporting initialized');
    } else {
      print('⚠️ SENTRY_DSN not configured - crash reporting disabled');
    }
  }
  
  // Initialize analytics
  AnalyticsService.initialize();
  
  // Initialize performance monitoring
  PerformanceMonitor().init();
  
  // Initialize timeago with English short locale
  timeago.setLocaleMessages('en_short', timeago.EnShortMessages());
  timeago.setDefaultLocale('en_short');
  
  // Initialize Supabase with auth options and extended timeout for rural areas
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL'] ?? '',
    anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? '',
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,  // PKCE flow for better security and session persistence (FIX for Issue #1)
      // Note: persistSession is enabled by default in Supabase Flutter
      autoRefreshToken: true,  // Auto-refresh tokens to maintain session
    ),
    realtimeClientOptions: const RealtimeClientOptions(
      timeout: Duration(seconds: 30),  // Extended for rural connectivity
    ),
  );
  
  // Set up global error handlers
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    if (!kDebugMode) {
      CrashReportingService.reportError(
        details.exception,
        details.stack,
        hint: 'Flutter Framework Error',
      );
    }
  };
  
  // Catch errors outside Flutter framework
  PlatformDispatcher.instance.onError = (error, stack) {
    if (!kDebugMode) {
      CrashReportingService.reportError(
        error,
        stack,
        hint: 'Platform Error',
      );
    }
    return true;
  };
  
  // Sentry temporarily disabled for build
  /*
  if (!kDebugMode && dotenv.env['SENTRY_DSN']?.isNotEmpty == true) {
    await SentryFlutter.init(
      (options) {
        options.dsn = dotenv.env['SENTRY_DSN'];
        options.tracesSampleRate = 1.0;
      },
      appRunner: () => runApp(const ProviderScope(child: AgriConnectApp())),
    );
  } else {
    runApp(const ProviderScope(child: AgriConnectApp()));
  }
  */
  runApp(const ProviderScope(child: AgriConnectApp()));
}

class AgriConnectApp extends ConsumerStatefulWidget {
  const AgriConnectApp({super.key});

  @override
  ConsumerState<AgriConnectApp> createState() => _AgriConnectAppState();
}

class _AgriConnectAppState extends ConsumerState<AgriConnectApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkSessionOnStartup();
    _checkNotificationPermissions();
  }

  Future<void> _checkNotificationPermissions() async {
    // Wait for first frame to ensure context is ready
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      
      try {
        await NotificationPermissionService.showFirstLaunchPermissionDialog(context);
      } catch (e) {
        // Silently fail if service unavailable
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // App resumed - check session validity
      _checkSessionValidity();
    }
  }

  Future<void> _checkSessionOnStartup() async {
    final isAuthenticated = ref.read(isAuthenticatedProvider);
    if (!isAuthenticated) return;

    final isExpired = await SessionManager.isSessionExpired();
    if (isExpired && mounted) {
      // Session expired - force logout
      await ref.read(authNotifierProvider).signOut();
    }
  }

  Future<void> _checkSessionValidity() async {
    final isAuthenticated = ref.read(isAuthenticatedProvider);
    if (!isAuthenticated) return;

    final isExpired = await SessionManager.isSessionExpired();
    if (isExpired && mounted) {
      // Session expired - force logout and show message
      await ref.read(authNotifierProvider).signOut();
      // Router will automatically redirect to login
    } else {
      // Session still valid - update activity
      await SessionManager.updateLastActivity();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final isOnline = ref.watch(isOnlineProvider);
    final maintenanceStatus = ref.watch(maintenanceModeProvider);
    final currentUser = ref.watch(currentUserProvider);

    // Check if maintenance mode is enabled
    final isInMaintenance = maintenanceStatus.when(
      data: (status) {
        // Allow admins to bypass maintenance mode
        final user = currentUser.value;
        if (user?.role == UserRole.admin) {
          return false;
        }
        return status.isEnabled;
      },
      loading: () => false,
      error: (_, __) => false,
    );

    // Show maintenance screen if enabled
    if (isInMaintenance) {
      final message = maintenanceStatus.maybeWhen(
        data: (status) => status.message,
        orElse: () => 'We are currently performing maintenance. Please check back soon!',
      );
      
      return MaterialApp(
        title: 'AgriConnect',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        home: MaintenanceScreen(message: message),
      );
    }

    // Wrap entire app with ErrorBoundary for production-grade error handling
    return ErrorBoundary(
      child: MaterialApp.router(
        title: 'AgriConnect',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        routerConfig: router,
        builder: (context, child) {
          // FIX for Issue #7: Wrap entire app with SafeArea to prevent overlap with system UI
          return SafeArea(
            top: true,  // Respect system status bar
            bottom: false,  // Allow navigation bar to extend to bottom (Material 3 design)
            child: KeyboardShortcuts(
              child: Column(
                children: [
                  // Test mode banner (admin switched to farmer/buyer)
                  const TestModeBanner(),
                  
                  // Modern network status banner (Material 3 design)
                  const NetworkStatusBanner(),
                  
                  Expanded(child: child ?? const SizedBox()),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
