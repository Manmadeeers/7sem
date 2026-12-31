import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Вариант 13. В нуле кривая начинается точно с 0.
class ExponentialInCurve extends Curve {
  const ExponentialInCurve();

  @override
  double transformInternal(double t) {
    return t == 0 ? 0 : math.pow(2, 10 * (t - 1)).toDouble();
  }
}

extension StaggeredSteps on Animation<double> {
  Animation<double> step(double start, double end) {
    return drive(
      CurveTween(curve: Interval(start, end, curve: Curves.easeOutCubic)),
    );
  }
}

class FavoriteIcon extends StatefulWidget {
  const FavoriteIcon({super.key, required this.favorite});

  final bool favorite;

  @override
  State<FavoriteIcon> createState() => _FavoriteIconState();
}

class _FavoriteIconState extends State<FavoriteIcon>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );
  late final _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.35), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1.35, end: 1.0), weight: 60),
  ]).animate(_pulse);

  @override
  void didUpdateWidget(FavoriteIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.favorite != oldWidget.favorite) {
      _pulse.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.favorite ? ShopColors.orange : ShopColors.ink;
    return ScaleTransition(
      scale: _scale,
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: color),
        duration: const Duration(milliseconds: 260),
        builder: (context, value, child) => Icon(
          widget.favorite ? Icons.favorite : Icons.favorite_border,
          color: value,
          size: 21,
        ),
      ),
    );
  }
}
