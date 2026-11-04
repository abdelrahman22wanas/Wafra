import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/motion.dart';

/// A single shimmering placeholder block.
///
/// The shimmer sweeps once every [AppMotion.shimmer] (1200 ms). When the
/// platform asks to reduce motion the block is rendered as a static fill and no
/// animation runs (so nothing keeps scheduling frames).
class SkeletonLoader extends StatefulWidget {
  const SkeletonLoader({
    super.key,
    this.width,
    this.widthFactor,
    this.height = AppSizes.iconSm,
    this.radius = AppRadius.smAll,
    this.shape = BoxShape.rectangle,
  });

  /// A single text line placeholder (16 dp tall by default).
  const SkeletonLoader.line({
    super.key,
    this.width,
    this.widthFactor,
    this.height = AppSizes.iconSm,
    this.radius = AppRadius.smAll,
  }) : shape = BoxShape.rectangle;

  /// A circular avatar / thumbnail placeholder.
  const SkeletonLoader.circle({
    super.key,
    double size = AppSizes.illustrationMd,
  })  : width = size,
        widthFactor = null,
        height = size,
        radius = AppRadius.pillAll,
        shape = BoxShape.circle;

  /// Fixed width. Takes precedence over [widthFactor].
  final double? width;

  /// Fraction of the available width (used when [width] is null).
  final double? widthFactor;

  final double height;
  final BorderRadius radius;
  final BoxShape shape;

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.shimmer,
  );
  bool _reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _reduce = true;
      if (_controller.isAnimating) {
        _controller.stop();
      }
      _controller.value = 0;
    } else {
      _reduce = false;
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final base = colors.skeletonBase;
    final highlight = colors.skeletonHighlight;

    final block = Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: base,
        shape: widget.shape,
        borderRadius: widget.shape == BoxShape.rectangle ? widget.radius : null,
      ),
    );

    Widget sized = block;
    if (widget.width == null && widget.widthFactor != null) {
      sized = FractionallySizedBox(
        widthFactor: widget.widthFactor,
        alignment: AlignmentDirectional.centerStart,
        child: block,
      );
    }

    if (_reduce) {
      return sized;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              colors: [base, highlight, base],
              stops: const [0.25, 0.5, 0.75],
              begin: Alignment(-1 - 2 * (1 - t), 0),
              end: Alignment(1 - 2 * (1 - t), 0),
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: sized,
    );
  }
}

/// A short stack of skeleton lines, useful for list/card placeholders.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.lines = 3, this.width});

  final int lines;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < lines; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          SkeletonLoader(
            width: i == lines - 1 ? (width ?? 240) * 0.6 : width,
          ),
        ],
      ],
    );
  }
}
