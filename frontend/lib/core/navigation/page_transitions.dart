import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Custom page transition animations for smooth navigation
class PageTransitions {
  /// Slide transition from right to left
  static Page<T> slideTransition<T extends Object?>(
    Widget child,
    GoRouterState state, {
    Duration duration = const Duration(milliseconds: 300),
    Curve curve = Curves.easeInOut,
  }) {
    return CustomTransitionPage<T>(
      key: state.pageKey,
      child: child,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(1.0, 0.0);
        const end = Offset.zero;
        final tween = Tween(begin: begin, end: end).chain(
          CurveTween(curve: curve),
        );
        final offsetAnimation = animation.drive(tween);

        return SlideTransition(
          position: offsetAnimation,
          child: child,
        );
      },
    );
  }

  /// Fade transition
  static Page<T> fadeTransition<T extends Object?>(
    Widget child,
    GoRouterState state, {
    Duration duration = const Duration(milliseconds: 300),
    Curve curve = Curves.easeInOut,
  }) {
    return CustomTransitionPage<T>(
      key: state.pageKey,
      child: child,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final fadeAnimation = animation.drive(
          CurveTween(curve: curve),
        );

        return FadeTransition(
          opacity: fadeAnimation,
          child: child,
        );
      },
    );
  }

  /// Scale transition with fade
  static Page<T> scaleTransition<T extends Object?>(
    Widget child,
    GoRouterState state, {
    Duration duration = const Duration(milliseconds: 300),
    Curve curve = Curves.easeInOut,
  }) {
    return CustomTransitionPage<T>(
      key: state.pageKey,
      child: child,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final scaleAnimation = animation.drive(
          Tween(begin: 0.8, end: 1.0).chain(
            CurveTween(curve: curve),
          ),
        );
        final fadeAnimation = animation.drive(
          CurveTween(curve: curve),
        );

        return ScaleTransition(
          scale: scaleAnimation,
          child: FadeTransition(
            opacity: fadeAnimation,
            child: child,
          ),
        );
      },
    );
  }

  /// Slide up transition (for modals/bottom sheets)
  static Page<T> slideUpTransition<T extends Object?>(
    Widget child,
    GoRouterState state, {
    Duration duration = const Duration(milliseconds: 300),
    Curve curve = Curves.easeInOut,
  }) {
    return CustomTransitionPage<T>(
      key: state.pageKey,
      child: child,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(0.0, 1.0);
        const end = Offset.zero;
        final tween = Tween(begin: begin, end: end).chain(
          CurveTween(curve: curve),
        );
        final offsetAnimation = animation.drive(tween);

        return SlideTransition(
          position: offsetAnimation,
          child: child,
        );
      },
    );
  }

  /// Custom transition with both slide and fade
  static Page<T> slideFadeTransition<T extends Object?>(
    Widget child,
    GoRouterState state, {
    Duration duration = const Duration(milliseconds: 350),
    Curve curve = Curves.easeInOut,
    Offset slideBegin = const Offset(0.3, 0.0),
  }) {
    return CustomTransitionPage<T>(
      key: state.pageKey,
      child: child,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final slideAnimation = animation.drive(
          Tween(begin: slideBegin, end: Offset.zero).chain(
            CurveTween(curve: curve),
          ),
        );
        final fadeAnimation = animation.drive(
          CurveTween(curve: curve),
        );

        return SlideTransition(
          position: slideAnimation,
          child: FadeTransition(
            opacity: fadeAnimation,
            child: child,
          ),
        );
      },
    );
  }

  /// No transition (instant)
  static Page<T> noTransition<T extends Object?>(
    Widget child,
    GoRouterState state,
  ) {
    return MaterialPage<T>(
      key: state.pageKey,
      child: child,
    );
  }
}

/// Transition types enum for easy configuration
enum TransitionType {
  slide,
  fade,
  scale,
  slideUp,
  slideFade,
  none,
}

/// Extension to easily apply transitions
extension TransitionTypeExtension on TransitionType {
  Page<T> buildPage<T extends Object?>(
    Widget child,
    GoRouterState state, {
    Duration? duration,
    Curve? curve,
  }) {
    switch (this) {
      case TransitionType.slide:
        return PageTransitions.slideTransition<T>(
          child,
          state,
          duration: duration ?? const Duration(milliseconds: 300),
          curve: curve ?? Curves.easeInOut,
        );
      case TransitionType.fade:
        return PageTransitions.fadeTransition<T>(
          child,
          state,
          duration: duration ?? const Duration(milliseconds: 300),
          curve: curve ?? Curves.easeInOut,
        );
      case TransitionType.scale:
        return PageTransitions.scaleTransition<T>(
          child,
          state,
          duration: duration ?? const Duration(milliseconds: 300),
          curve: curve ?? Curves.easeInOut,
        );
      case TransitionType.slideUp:
        return PageTransitions.slideUpTransition<T>(
          child,
          state,
          duration: duration ?? const Duration(milliseconds: 300),
          curve: curve ?? Curves.easeInOut,
        );
      case TransitionType.slideFade:
        return PageTransitions.slideFadeTransition<T>(
          child,
          state,
          duration: duration ?? const Duration(milliseconds: 350),
          curve: curve ?? Curves.easeInOut,
        );
      case TransitionType.none:
        return PageTransitions.noTransition<T>(child, state);
    }
  }
}