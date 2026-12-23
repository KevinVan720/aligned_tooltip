import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Builds the path of the tail of a tooltip from the tip of the tail
/// ([point1]) and the two points of its base ([point2] and [point3]).
typedef TailBuilder = Path Function(
  Offset point1,
  Offset point2,
  Offset point3,
);

/// Tells a [TooltipBubble] where its target is.
///
/// This is only known once the bubble has been laid out and positioned. The
/// bubble is not always a direct child of the widget that positions it, because
/// there is a transition between them, so they share this object.
class TooltipPlacement {
  RenderTooltipBubble? _bubble;

  /// The side of the target the bubble is on.
  AxisDirection get direction => _direction;
  AxisDirection _direction = AxisDirection.down;

  /// The center of the target, relative to the top left corner of the bubble.
  Offset get target => _target;
  Offset _target = Offset.zero;

  /// Sets where the target is and repaints the bubble if that changed.
  void update(AxisDirection direction, Offset target) {
    if (_direction == direction && _target == target) return;
    _direction = direction;
    _target = target;
    _bubble?.markNeedsPaint();
  }
}

/// Paints the background, the shadow and the tail of a tooltip behind [child],
/// and the border on top of it.
class TooltipBubble extends SingleChildRenderObjectWidget {
  /// Creates the bubble of a tooltip.
  const TooltipBubble({
    super.key,
    required Widget super.child,
    required this.placement,
    required this.targetSize,
    required this.offset,
    required this.borderRadius,
    required this.borderSide,
    required this.tailBaseWidth,
    required this.tailLength,
    required this.tailBuilder,
    required this.textDirection,
    required this.backgroundColor,
    required this.shadow,
    required this.elevation,
  });

  /// Where the target is.
  final TooltipPlacement placement;

  /// The size of the target.
  final Size targetSize;

  /// The space between the target and the tip of the tail.
  final double offset;

  /// The border radius of the bubble.
  final BorderRadiusGeometry borderRadius;

  /// The line along the inside of the edge of the bubble and the tail.
  final BorderSide borderSide;

  /// The width of the tail where it meets the bubble.
  final double tailBaseWidth;

  /// The distance from the tip of the tail to the bubble.
  final double tailLength;

  /// Builds the path of the tail.
  final TailBuilder tailBuilder;

  /// The direction used to resolve [borderRadius].
  final TextDirection textDirection;

  /// The color of the bubble and the tail.
  final Color backgroundColor;

  /// The color and the offset of the shadow.
  final Shadow shadow;

  /// The elevation the shadow is painted for.
  final double elevation;

  @override
  RenderTooltipBubble createRenderObject(BuildContext context) {
    return RenderTooltipBubble(
      placement: placement,
      targetSize: targetSize,
      offset: offset,
      borderRadius: borderRadius,
      borderSide: borderSide,
      tailBaseWidth: tailBaseWidth,
      tailLength: tailLength,
      tailBuilder: tailBuilder,
      textDirection: textDirection,
      backgroundColor: backgroundColor,
      shadow: shadow,
      elevation: elevation,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderTooltipBubble renderObject,
  ) {
    renderObject
      ..placement = placement
      ..targetSize = targetSize
      ..offset = offset
      ..borderRadius = borderRadius
      ..borderSide = borderSide
      ..tailBaseWidth = tailBaseWidth
      ..tailLength = tailLength
      ..tailBuilder = tailBuilder
      ..textDirection = textDirection
      ..backgroundColor = backgroundColor
      ..shadow = shadow
      ..elevation = elevation;
  }
}

/// The render object of [TooltipBubble].
class RenderTooltipBubble extends RenderProxyBox {
  /// Creates the render object of a [TooltipBubble].
  RenderTooltipBubble({
    required TooltipPlacement placement,
    required Size targetSize,
    required double offset,
    required BorderRadiusGeometry borderRadius,
    required BorderSide borderSide,
    required double tailBaseWidth,
    required double tailLength,
    required TailBuilder tailBuilder,
    required TextDirection textDirection,
    required Color backgroundColor,
    required Shadow shadow,
    required double elevation,
  })  : _placement = placement,
        _targetSize = targetSize,
        _offset = offset,
        _borderRadius = borderRadius,
        _borderSide = borderSide,
        _tailBaseWidth = tailBaseWidth,
        _tailLength = tailLength,
        _tailBuilder = tailBuilder,
        _textDirection = textDirection,
        _backgroundColor = backgroundColor,
        _shadow = shadow,
        _elevation = elevation;

  /// See [TooltipBubble.placement].
  TooltipPlacement get placement => _placement;
  TooltipPlacement _placement;
  set placement(TooltipPlacement value) {
    if (_placement == value) return;
    if (_placement._bubble == this) {
      _placement._bubble = null;
    }
    _placement = value;
    if (attached) {
      _placement._bubble = this;
    }
    markNeedsPaint();
  }

  /// See [TooltipBubble.targetSize].
  Size get targetSize => _targetSize;
  Size _targetSize;
  set targetSize(Size value) {
    if (_targetSize == value) return;
    _targetSize = value;
    markNeedsPaint();
  }

  /// See [TooltipBubble.offset].
  double get offset => _offset;
  double _offset;
  set offset(double value) {
    if (_offset == value) return;
    _offset = value;
    markNeedsPaint();
  }

  /// See [TooltipBubble.borderRadius].
  BorderRadiusGeometry get borderRadius => _borderRadius;
  BorderRadiusGeometry _borderRadius;
  set borderRadius(BorderRadiusGeometry value) {
    if (_borderRadius == value) return;
    _borderRadius = value;
    markNeedsPaint();
  }

  /// See [TooltipBubble.borderSide].
  BorderSide get borderSide => _borderSide;
  BorderSide _borderSide;
  set borderSide(BorderSide value) {
    if (_borderSide == value) return;
    _borderSide = value;
    markNeedsPaint();
  }

  /// See [TooltipBubble.tailBaseWidth].
  double get tailBaseWidth => _tailBaseWidth;
  double _tailBaseWidth;
  set tailBaseWidth(double value) {
    if (_tailBaseWidth == value) return;
    _tailBaseWidth = value;
    markNeedsPaint();
  }

  /// See [TooltipBubble.tailLength].
  double get tailLength => _tailLength;
  double _tailLength;
  set tailLength(double value) {
    if (_tailLength == value) return;
    _tailLength = value;
    markNeedsPaint();
  }

  /// See [TooltipBubble.tailBuilder].
  TailBuilder get tailBuilder => _tailBuilder;
  TailBuilder _tailBuilder;
  set tailBuilder(TailBuilder value) {
    if (_tailBuilder == value) return;
    _tailBuilder = value;
    markNeedsPaint();
  }

  /// See [TooltipBubble.textDirection].
  TextDirection get textDirection => _textDirection;
  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (_textDirection == value) return;
    _textDirection = value;
    markNeedsPaint();
  }

  /// See [TooltipBubble.backgroundColor].
  Color get backgroundColor => _backgroundColor;
  Color _backgroundColor;
  set backgroundColor(Color value) {
    if (_backgroundColor == value) return;
    _backgroundColor = value;
    markNeedsPaint();
  }

  /// See [TooltipBubble.shadow].
  Shadow get shadow => _shadow;
  Shadow _shadow;
  set shadow(Shadow value) {
    if (_shadow == value) return;
    _shadow = value;
    markNeedsPaint();
  }

  /// See [TooltipBubble.elevation].
  double get elevation => _elevation;
  double _elevation;
  set elevation(double value) {
    if (_elevation == value) return;
    _elevation = value;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _placement._bubble = this;
  }

  @override
  void detach() {
    if (_placement._bubble == this) {
      _placement._bubble = null;
    }
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final rect = offset & size;

    // A tooltip without content has no bubble either.
    if (rect.isEmpty) {
      super.paint(context, offset);
      return;
    }

    final radius = borderRadius.resolve(textDirection);
    final bubble = Path()..addRRect(radius.toRRect(rect));
    final tail = _buildTail(
      rect: rect,
      radius: radius,
      target: offset + placement.target,
    );
    final path = Path.from(bubble)..addPath(tail, Offset.zero);

    context.canvas
      ..drawShadow(path.shift(shadow.offset), shadow.color, elevation, false)
      ..drawPath(path, Paint()..color = backgroundColor);

    super.paint(context, offset);

    if (borderSide.style != BorderStyle.none) {
      _paintBorder(
        context.canvas,
        // Without the line between the bubble and the tail.
        Path.combine(PathOperation.union, bubble, tail),
      );
    }
  }

  /// Paints the [borderSide] along the inside of [outline].
  ///
  /// This is done on top of the content, like the border of a [Material], so
  /// that content with a background does not hide it.
  void _paintBorder(Canvas canvas, Path outline) {
    final paint = borderSide.toPaint();
    if (borderSide.width == 0) {
      // A hairline cannot be split into an inner and an outer half.
      canvas.drawPath(outline, paint);
      return;
    }
    canvas
      ..save()
      ..clipPath(outline)
      ..drawPath(outline, paint..strokeWidth = borderSide.width * 2)
      ..restore();
  }

  /// Whether [a] and [b] are equal, except for rounding errors.
  static bool _isClose(double a, double b) =>
      nearEqual(a, b, precisionErrorTolerance);

  Path _buildTail({
    required Rect rect,
    required BorderRadius radius,
    required Offset target,
  }) {
    // Clockwise around the triangle starting at the target center
    // point + offset
    double x = 0, y = 0, x2 = 0, y2 = 0, x3 = 0, y3 = 0;
    final targetWidthRadius = targetSize.width / 2;
    final targetHeightRadius = targetSize.height / 2;

    switch (placement.direction) {
      case AxisDirection.up:
        final baseLength = math.min(
          tailBaseWidth,
          (rect.right - rect.left) -
              (radius.bottomLeft.x + radius.bottomRight.x),
        );
        final halfBaseLength = baseLength / 2;
        final insetLeftCorner = rect.left + radius.bottomLeft.x;
        final insetRightCorner = rect.right - radius.bottomRight.x;

        if (insetLeftCorner > insetRightCorner) {
          // This happens when the content is so small, accounting for the
          // border radius messes up our measurements. Might as well not draw
          // a tail at this point
          break;
        }

        final offsetTarget = target.translate(0, -offset - targetHeightRadius);

        x = offsetTarget.dx;
        y = offsetTarget.dy;

        x2 = (math.min(offsetTarget.dx, insetRightCorner) - halfBaseLength)
            .clamp(insetLeftCorner, insetRightCorner);
        y2 = rect.bottom;

        x3 = (math.max(offsetTarget.dx, insetLeftCorner) + halfBaseLength)
            .clamp(insetLeftCorner, insetRightCorner);
        y3 = rect.bottom;
        break;
      case AxisDirection.down:
        final baseLength = math.min(
          tailBaseWidth,
          (rect.right - rect.left) - (radius.topLeft.x + radius.topRight.x),
        );
        final halfBaseLength = baseLength / 2;
        final insetLeftCorner = rect.left + radius.topLeft.x;
        final insetRightCorner = rect.right - radius.topRight.x;

        if (insetLeftCorner > insetRightCorner) break;

        final offsetTarget = target.translate(0, offset + targetHeightRadius);

        assert(_isClose(rect.top, offsetTarget.dy + tailLength));

        x = offsetTarget.dx;
        y = offsetTarget.dy;

        x2 = (math.max(offsetTarget.dx, insetLeftCorner) + halfBaseLength)
            .clamp(insetLeftCorner, insetRightCorner);
        y2 = rect.top;

        x3 = (math.min(offsetTarget.dx, insetRightCorner) - halfBaseLength)
            .clamp(insetLeftCorner, insetRightCorner);
        y3 = rect.top;
        break;
      case AxisDirection.left:
        final baseLength = math.min(
          tailBaseWidth,
          (rect.bottom - rect.top) - (radius.topRight.y + radius.bottomRight.y),
        );
        final halfBaseLength = baseLength / 2;
        final insetTopCorner = rect.top + radius.topRight.y;
        final insetBottomCorner = rect.bottom - radius.bottomRight.y;

        if (insetBottomCorner < insetTopCorner) break;

        final offsetTarget = target.translate(-offset - targetWidthRadius, 0.0);

        assert(_isClose(rect.right, offsetTarget.dx - tailLength));

        x = offsetTarget.dx;
        y = offsetTarget.dy;

        x2 = rect.right;
        y2 = (math.max(offsetTarget.dy, insetTopCorner) + halfBaseLength).clamp(
          insetTopCorner,
          insetBottomCorner,
        );

        x3 = rect.right;
        y3 = (math.min(offsetTarget.dy, insetBottomCorner) - halfBaseLength)
            .clamp(insetTopCorner, insetBottomCorner);

        break;
      case AxisDirection.right:
        final baseLength = math.min(
          tailBaseWidth,
          (rect.bottom - rect.top) - (radius.topLeft.y + radius.bottomLeft.y),
        );

        final halfBaseLength = baseLength / 2;
        final insetBottomCorner = rect.bottom - radius.bottomLeft.y;
        final insetTopCorner = rect.top + radius.topLeft.y;

        if (insetBottomCorner < insetTopCorner) break;

        final offsetTarget = target.translate(offset + targetWidthRadius, 0.0);

        assert(_isClose(rect.left, offsetTarget.dx + tailLength));

        x = offsetTarget.dx;
        y = offsetTarget.dy;

        x2 = rect.left;
        y2 = (math.min(offsetTarget.dy, insetBottomCorner) - halfBaseLength)
            .clamp(insetTopCorner, insetBottomCorner);

        x3 = rect.left;
        y3 = (math.max(offsetTarget.dy, insetTopCorner) + halfBaseLength).clamp(
          insetTopCorner,
          insetBottomCorner,
        );
        break;
    }

    return tailBuilder(Offset(x, y), Offset(x2, y2), Offset(x3, y3));
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<AxisDirection>('direction', placement.direction))
      ..add(DiagnosticsProperty<Offset>('target', placement.target))
      ..add(DiagnosticsProperty<Size>('targetSize', targetSize))
      ..add(DoubleProperty('offset', offset))
      ..add(
        DiagnosticsProperty<BorderRadiusGeometry>('borderRadius', borderRadius),
      )
      ..add(DiagnosticsProperty<BorderSide>('borderSide', borderSide))
      ..add(DoubleProperty('tailBaseWidth', tailBaseWidth))
      ..add(DoubleProperty('tailLength', tailLength))
      ..add(ObjectFlagProperty<TailBuilder>.has('tailBuilder', tailBuilder))
      ..add(EnumProperty<TextDirection>('textDirection', textDirection))
      ..add(ColorProperty('backgroundColor', backgroundColor))
      ..add(DiagnosticsProperty<Shadow>('shadow', shadow))
      ..add(DoubleProperty('elevation', elevation));
  }
}
