import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'page_transitions.dart';

/// Transition configuration for different route types
class TransitionConfig {
  final TransitionType type;
  final Duration duration;
  final Curve curve;
  final Offset? slideOffset;

  const TransitionConfig({
    required this.type,
    this.duration = const Duration(milliseconds: 300),
    this.curve = Curves.easeInOut,
    this.slideOffset,
  });

  /// Predefined configurations for common use cases
  static const TransitionConfig authFlow = TransitionConfig(
    type: TransitionType.slideFade,
    duration: Duration(milliseconds: 350),
    curve: Curves.easeInOutCubic,
  );

  static const TransitionConfig dashboard = TransitionConfig(
    type: TransitionType.slideFade,
    duration: Duration(milliseconds: 400),
    curve: Curves.easeInOut,
  );

  static const TransitionConfig modal = TransitionConfig(
    type: TransitionType.slideUp,
    duration: Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
  );

  static const TransitionConfig settings = TransitionConfig(
    type: TransitionType.fade,
    duration: Duration(milliseconds: 250),
    curve: Curves.easeInOut,
  );

  static const TransitionConfig navigation = TransitionConfig(
    type: TransitionType.slide,
    duration: Duration(milliseconds: 300),
    curve: Curves.easeInOut,
  );

  static const TransitionConfig verification = TransitionConfig(
    type: TransitionType.scale,
    duration: Duration(milliseconds: 350),
    curve: Curves.elasticOut,
  );

  static const TransitionConfig instant = TransitionConfig(
    type: TransitionType.none,
  );
}

/// Wrapper utility for creating consistent page transitions
class TransitionWrapper {
  /// Create a page with the specified transition configuration
  static Page<T> createPage<T extends Object?>(
    Widget child,
    GoRouterState state, {
    TransitionConfig config = TransitionConfig.navigation,
  }) {
    return config.type.buildPage<T>(
      child,
      state,
      duration: config.duration,
      curve: config.curve,
    );
  }

  /// Create an authentication flow page
  static Page<T> authPage<T extends Object?>(
    Widget child,
    GoRouterState state,
  ) {
    return createPage<T>(
      child,
      state,
      config: TransitionConfig.authFlow,
    );
  }

  /// Create a dashboard page
  static Page<T> dashboardPage<T extends Object?>(
    Widget child,
    GoRouterState state,
  ) {
    return createPage<T>(
      child,
      state,
      config: TransitionConfig.dashboard,
    );
  }

  /// Create a modal page
  static Page<T> modalPage<T extends Object?>(
    Widget child,
    GoRouterState state,
  ) {
    return createPage<T>(
      child,
      state,
      config: TransitionConfig.modal,
    );
  }

  /// Create a settings page
  static Page<T> settingsPage<T extends Object?>(
    Widget child,
    GoRouterState state,
  ) {
    return createPage<T>(
      child,
      state,
      config: TransitionConfig.settings,
    );
  }

  /// Create a navigation page
  static Page<T> navigationPage<T extends Object?>(
    Widget child,
    GoRouterState state,
  ) {
    return createPage<T>(
      child,
      state,
      config: TransitionConfig.navigation,
    );
  }

  /// Create a verification page
  static Page<T> verificationPage<T extends Object?>(
    Widget child,
    GoRouterState state,
  ) {
    return createPage<T>(
      child,
      state,
      config: TransitionConfig.verification,
    );
  }

  /// Create an instant page (no transition)
  static Page<T> instantPage<T extends Object?>(
    Widget child,
    GoRouterState state,
  ) {
    return createPage<T>(
      child,
      state,
      config: TransitionConfig.instant,
    );
  }
}

/// Extension methods for easier usage
extension GoRouterStateExtension on GoRouterState {
  /// Create a page with auth flow transition
  Page<T> authTransition<T extends Object?>(Widget child) {
    return TransitionWrapper.authPage<T>(child, this);
  }

  /// Create a page with dashboard transition
  Page<T> dashboardTransition<T extends Object?>(Widget child) {
    return TransitionWrapper.dashboardPage<T>(child, this);
  }

  /// Create a page with modal transition
  Page<T> modalTransition<T extends Object?>(Widget child) {
    return TransitionWrapper.modalPage<T>(child, this);
  }

  /// Create a page with settings transition
  Page<T> settingsTransition<T extends Object?>(Widget child) {
    return TransitionWrapper.settingsPage<T>(child, this);
  }

  /// Create a page with navigation transition
  Page<T> navigationTransition<T extends Object?>(Widget child) {
    return TransitionWrapper.navigationPage<T>(child, this);
  }

  /// Create a page with verification transition
  Page<T> verificationTransition<T extends Object?>(Widget child) {
    return TransitionWrapper.verificationPage<T>(child, this);
  }

  /// Create a page with no transition
  Page<T> instantTransition<T extends Object?>(Widget child) {
    return TransitionWrapper.instantPage<T>(child, this);
  }

  /// Create a page with custom transition
  Page<T> customTransition<T extends Object?>(
    Widget child, {
    required TransitionConfig config,
  }) {
    return TransitionWrapper.createPage<T>(child, this, config: config);
  }
}