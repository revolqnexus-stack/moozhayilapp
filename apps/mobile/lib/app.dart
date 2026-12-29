import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/constants/colors.dart';
import 'core/constants/radii.dart';
import 'core/routing/app_router.dart';
import 'core/widgets/server_clock_lifecycle.dart';
import 'core/services/storage_service.dart';
import 'features/auth/providers/auth_provider.dart';

/// Root widget of the Moozhayil application.
class MoozhayilApp extends ConsumerStatefulWidget {
  const MoozhayilApp({super.key});

  @override
  ConsumerState<MoozhayilApp> createState() => _MoozhayilAppState();
}

class _MoozhayilAppState extends ConsumerState<MoozhayilApp> {
  GoRouter? _router;
  var _sessionCallbacksWired = false;

  AuthState? _readAuthStateForRouter() {
    final auth = ref.read(authControllerProvider);
    if (auth.isLoading) {
      return null;
    }
    if (auth.hasError) {
      return const AuthState();
    }
    return auth.value;
  }

  @override
  Widget build(BuildContext context) {
    if (!_sessionCallbacksWired) {
      _sessionCallbacksWired = true;
      ref.read(storageServiceProvider).onTokensCleared = () {
        ref.invalidate(authControllerProvider);
      };
    }

    _router ??= createAppRouter(readAuthState: _readAuthStateForRouter);

    ref.listen(authControllerProvider, (_, _) {
      _router!.refresh();
    });
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        // Edge-to-edge: content draws behind the Android nav bar, and every
        // sticky bar pads by the bottom inset (see StickyBottomBar).
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
    );

    return MaterialApp.router(
      title: 'Moozhayil',
      debugShowCheckedModeBanner: false,
      routerConfig: _router!,
      theme: _buildTheme(),
      // Dark mode is not designed yet: always render the light theme, even
      // when the device is in dark mode.
      themeMode: ThemeMode.light,
      builder: (context, child) {
        // Honour the OS text size but cap it so fixed-layout chrome (bars,
        // chips, buttons) stays usable at the largest accessibility sizes.
        return MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.35,
          child: ServerClockLifecycle(child: child ?? const SizedBox.shrink()),
        );
      },
    );
  }

  ThemeData _buildTheme() {
    final baseTextTheme = GoogleFonts.interTextTheme(const TextTheme());

    const fadeTransitions = PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _FadePageTransitionsBuilder(),
        TargetPlatform.iOS: _FadePageTransitionsBuilder(),
        TargetPlatform.macOS: _FadePageTransitionsBuilder(),
        TargetPlatform.windows: _FadePageTransitionsBuilder(),
        TargetPlatform.linux: _FadePageTransitionsBuilder(),
        TargetPlatform.fuchsia: _FadePageTransitionsBuilder(),
      },
    );

    return ThemeData(
      useMaterial3: false,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.paper,
      pageTransitionsTheme: fadeTransitions,
      colorScheme: const ColorScheme.light(
        primary: AppColors.brandBurgundy,
        onPrimary: AppColors.cream,
        secondary: AppColors.gold,
        onSecondary: AppColors.ink,
        surface: AppColors.bgWhite,
        onSurface: AppColors.textPrimary,
        error: AppColors.error,
        onError: AppColors.bgWhite,
      ),
      primaryColor: AppColors.brandBurgundy,
      textTheme: baseTextTheme.copyWith(
        bodyLarge: baseTextTheme.bodyLarge?.copyWith(
          color: AppColors.textSecondary,
        ),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          color: AppColors.textSecondary,
        ),
        bodySmall: baseTextTheme.bodySmall?.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.brandBurgundy,
        selectionColor: AppColors.goldTrace,
        selectionHandleColor: AppColors.brandBurgundy,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.paper,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      inputDecorationTheme: const InputDecorationTheme(
        border: InputBorder.none,
        filled: false,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.brandBurgundy,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.brandBurgundy
              : AppColors.bgWhite,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.brandBurgundy.withValues(alpha: 0.35)
              : AppColors.borderStrong,
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.brandBurgundy
              : AppColors.controlBorder,
        ),
      ),
      checkboxTheme: const CheckboxThemeData(
        side: BorderSide(color: AppColors.controlBorder, width: 1.5),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.bgWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.bottomSheet),
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.brandBurgundy,
        inactiveTrackColor: AppColors.border,
        thumbColor: AppColors.brandBurgundy,
      ),
    );
  }
}

/// Refined fade + subtle slide for route transitions.
class _FadePageTransitionsBuilder extends PageTransitionsBuilder {
  const _FadePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final slide = Tween<Offset>(
      begin: const Offset(0, 0.02),
      end: Offset.zero,
    ).animate(curved);

    return FadeTransition(
      opacity: curved,
      child: SlideTransition(position: slide, child: child),
    );
  }
}
