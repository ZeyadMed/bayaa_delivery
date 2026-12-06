import 'package:flutter/widgets.dart';

/// App-wide custom scroll physics to fine-tune drag sensitivity and momentum.
class AppScrollPhysics extends BouncingScrollPhysics {
  final double dragMultiplier;
  final double momentumMultiplier;

  const AppScrollPhysics({
    super.parent,
    this.dragMultiplier = 1.0,
    this.momentumMultiplier = 0.85,
  }) : assert(dragMultiplier > 0), assert(momentumMultiplier > 0);

  @override
  AppScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return AppScrollPhysics(
      parent: buildParent(ancestor),
      dragMultiplier: dragMultiplier,
      momentumMultiplier: momentumMultiplier,
    );
  }

  /// Scale user drag offset to make scrolling feel heavier/lighter.
  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    final scaled = offset / dragMultiplier;
    return super.applyPhysicsToUserOffset(position, scaled);
  }

  /// Tweak carried momentum from flings to be a bit calmer.
  @override
  double carriedMomentum(double existingVelocity) {
    final base = super.carriedMomentum(existingVelocity);
    return base * momentumMultiplier;
  }
}


