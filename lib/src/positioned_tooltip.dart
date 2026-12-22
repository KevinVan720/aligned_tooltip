import 'dart:math' as math;

import 'package:aligned_tooltip/src/tooltip_bubble.dart';
import 'package:aligned_tooltip/src/utils/get_axis_direction.dart';
import 'package:aligned_tooltip/src/utils/get_position_dependent_offset.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Places [child] on one of the sides of a target.
///
/// It fills the available space. The [child] contains a [TooltipBubble] that
/// uses the same [placement].
class PositionedTooltip extends SingleChildRenderObjectWidget {
  /// Creates a positioned tooltip.
  const PositionedTooltip({
    super.key,
    required Widget super.child,
    required this.placement,
    required this.margin,
    required this.targetSize,
    required this.target,
    required this.offset,
    required this.preferredDirection,
    required this.tailLength,
    required this.textDirection,
    required this.scrollPosition,
  });

  /// Tells the bubble where the target is.
  final TooltipPlacement placement;

  /// The space to keep between [child] and the edges of the available space.
  final EdgeInsetsGeometry margin;

  /// The size of the target.
  final Size targetSize;

  /// The center of the target.
  final Offset target;

  /// The space between the target and the tip of the tail.
  final double offset;

  /// The side of the target to place [child] on if there is enough space.
  final AxisDirection preferredDirection;

  /// The distance from the tip of the tail to [child].
  final double tailLength;

  /// The direction used to resolve [margin].
  final TextDirection textDirection;

  /// The scroll view that contains the target, whose hidden part can be used by
  /// [child] as well.
  final ScrollPosition? scrollPosition;

  @override
  RenderPositionedTooltip createRenderObject(BuildContext context) {
    return RenderPositionedTooltip(
      placement: placement,
      margin: margin,
      targetSize: targetSize,
      target: target,
      offset: offset,
      preferredDirection: preferredDirection,
      tailLength: tailLength,
      textDirection: textDirection,
      scrollPosition: scrollPosition,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderPositionedTooltip renderObject,
  ) {
    renderObject
      ..placement = placement
      ..margin = margin
      ..targetSize = targetSize
      ..target = target
      ..offset = offset
      ..preferredDirection = preferredDirection
      ..tailLength = tailLength
      ..textDirection = textDirection
      ..scrollPosition = scrollPosition;
  }
}

/// The render object of [PositionedTooltip].
class RenderPositionedTooltip extends RenderShiftedBox {
  /// Creates the render object of a [PositionedTooltip].
  RenderPositionedTooltip({
    RenderBox? child,
    required TooltipPlacement placement,
    required EdgeInsetsGeometry margin,
    required Size targetSize,
    required Offset target,
    required double offset,
    required AxisDirection preferredDirection,
    required double tailLength,
    required TextDirection textDirection,
    required ScrollPosition? scrollPosition,
  })  : _placement = placement,
        _margin = margin,
        _targetSize = targetSize,
        _target = target,
        _offset = offset,
        _preferredDirection = preferredDirection,
        _tailLength = tailLength,
        _textDirection = textDirection,
        _scrollPosition = scrollPosition,
        super(child);

  /// The side of the target the tooltip is placed on, computed during layout.
  late AxisDirection axisDirection = _preferredDirection;

  /// See [PositionedTooltip.placement].
  TooltipPlacement get placement => _placement;
  TooltipPlacement _placement;
  set placement(TooltipPlacement value) {
    if (_placement == value) return;
    _placement = value;
    markNeedsLayout();
  }

  /// See [PositionedTooltip.margin].
  EdgeInsetsGeometry get margin => _margin;
  EdgeInsetsGeometry _margin;
  set margin(EdgeInsetsGeometry value) {
    if (_margin == value) return;
    _margin = value;
    markNeedsLayout();
  }

  /// See [PositionedTooltip.targetSize].
  Size get targetSize => _targetSize;
  Size _targetSize;
  set targetSize(Size value) {
    if (_targetSize == value) return;
    _targetSize = value;
    markNeedsLayout();
  }

  /// See [PositionedTooltip.target].
  Offset get target => _target;
  Offset _target;
  set target(Offset value) {
    if (_target == value) return;
    _target = value;
    markNeedsLayout();
  }

  /// See [PositionedTooltip.offset].
  double get offset => _offset;
  double _offset;
  set offset(double value) {
    if (_offset == value) return;
    _offset = value;
    markNeedsLayout();
  }

  /// See [PositionedTooltip.preferredDirection].
  AxisDirection get preferredDirection => _preferredDirection;
  AxisDirection _preferredDirection;
  set preferredDirection(AxisDirection value) {
    if (_preferredDirection == value) return;
    _preferredDirection = value;
    markNeedsLayout();
  }

  /// See [PositionedTooltip.tailLength].
  double get tailLength => _tailLength;
  double _tailLength;
  set tailLength(double value) {
    if (_tailLength == value) return;
    _tailLength = value;
    markNeedsLayout();
  }

  /// See [PositionedTooltip.textDirection].
  TextDirection get textDirection => _textDirection;
  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (_textDirection == value) return;
    _textDirection = value;
    markNeedsLayout();
  }

  /// See [PositionedTooltip.scrollPosition].
  ScrollPosition? get scrollPosition => _scrollPosition;
  ScrollPosition? _scrollPosition;
  set scrollPosition(ScrollPosition? value) {
    if (_scrollPosition == value) return;
    _scrollPosition = value;
    markNeedsLayout();
  }

  /// The space between the target and the child.
  double get offsetAndTailLength => offset + tailLength;

  @override
  BoxConstraints get constraints => super.constraints.loosen();

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    return _computeDryGeometry(constraints).size;
  }

  @override
  double? computeDryBaseline(
    covariant BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final maybeChild = child;
    final geometry = _computeDryGeometry(constraints);
    final childConstraints = geometry.childConstraints;
    if (maybeChild == null || childConstraints == null) {
      return null;
    }

    final childBaseline = maybeChild.getDryBaseline(childConstraints, baseline);
    if (childBaseline == null) {
      return null;
    }
    return childBaseline + geometry.childOffset.dy;
  }

  /// Computes what [performLayout] would do with [constraints], without
  /// laying out the child.
  ({Size size, Offset childOffset, BoxConstraints? childConstraints})
      _computeDryGeometry(BoxConstraints constraints) {
    // [performLayout] uses loosened constraints, see [constraints].
    final looseConstraints = constraints.loosen();
    final maybeChild = child;
    final resolvedMargin = margin.resolve(textDirection);

    if (maybeChild == null) {
      return (
        size: looseConstraints.constrain(resolvedMargin.collapsedSize),
        childOffset: Offset.zero,
        childConstraints: null,
      );
    }

    final spaceAroundTarget = looseConstraints.deflate(resolvedMargin);
    final childSize = _hasIntrinsicSize(maybeChild)
        ? _getIntrinsicSize(maybeChild, spaceAroundTarget)
        : maybeChild.getDryLayout(spaceAroundTarget);
    final newAxisDirection = getAxisDirection(
      targetSize: targetSize,
      target: target,
      preferredDirection: preferredDirection,
      offsetAndTail: offsetAndTailLength,
      margin: resolvedMargin,
      size: looseConstraints.biggest,
      childSize: childSize,
      scrollPosition: scrollPosition,
    );
    final quadrantConstraints = _getQuadrantConstraints(
      looseConstraints,
      newAxisDirection,
      scrollPosition,
      resolvedMargin,
    );
    final childDrySize = maybeChild.getDryLayout(quadrantConstraints);

    final size = looseConstraints.constrain(
      Size(
        looseConstraints.maxWidth == double.infinity
            ? childDrySize.width
            : double.infinity,
        looseConstraints.maxHeight == double.infinity
            ? childDrySize.height
            : double.infinity,
      ),
    );
    final childOffset = getPositionDependentOffset(
      axisDirection: newAxisDirection,
      childSize: childDrySize,
      margin: resolvedMargin,
      offsetAndTail: offsetAndTailLength,
      size: size,
      target: target,
      targetSize: targetSize,
      scrollPosition: scrollPosition,
    );

    return (
      size: size,
      childOffset: childOffset,
      childConstraints: quadrantConstraints,
    );
  }

  /// The size used to decide on which side of the target the child goes.
  Size _measureChild(RenderBox child, BoxConstraints constraints) {
    if (_hasIntrinsicSize(child)) {
      return _getIntrinsicSize(child, constraints);
    }

    // The child is laid out again with the constraints of that side.
    child.layout(constraints, parentUsesSize: true);
    return child.size;
  }

  Size _getIntrinsicSize(RenderBox child, BoxConstraints constraints) {
    // This is not the dry layout size, because a child that wants to be as
    // large as possible, like a [Column], would not fit on any side.
    return Size(
      child.getMinIntrinsicWidth(constraints.maxHeight),
      child.getMinIntrinsicHeight(constraints.maxWidth),
    );
  }

  /// Whether the intrinsic size of [object] can be computed.
  ///
  /// Widgets that build their children during layout, like a [LayoutBuilder] or
  /// a [ListView], do not support it: they throw in debug mode, and pretend to
  /// be empty in release mode.
  static bool _hasIntrinsicSize(RenderObject object) {
    // The type parameters depend on the version of Flutter.
    // ignore: strict_raw_type
    if (object is RenderConstrainedLayoutBuilder ||
        object is RenderViewportBase ||
        object is RenderTwoDimensionalViewport) {
      return false;
    }
    if (object is RenderConstrainedBox &&
        object.additionalConstraints.isTight &&
        object.additionalConstraints.biggest.isFinite) {
      // The size does not depend on the children.
      return true;
    }

    var result = true;
    object.visitChildren((child) {
      result = result && _hasIntrinsicSize(child);
    });
    return result;
  }

  @override
  void performLayout() {
    final maybeChild = child;
    final resolvedMargin = margin.resolve(textDirection);

    if (maybeChild == null) {
      size = constraints.constrain(resolvedMargin.collapsedSize);
      return;
    }

    final childSize = _measureChild(
      maybeChild,
      constraints.deflate(resolvedMargin),
    );

    axisDirection = getAxisDirection(
      targetSize: targetSize,
      target: target,
      preferredDirection: preferredDirection,
      offsetAndTail: offsetAndTailLength,
      margin: resolvedMargin,
      size: constraints.biggest,
      childSize: childSize,
      scrollPosition: scrollPosition,
    );
    final childParentData = maybeChild.parentData as BoxParentData;
    final quadrantConstraints = _getQuadrantConstraints(
      constraints,
      axisDirection,
      scrollPosition,
      resolvedMargin,
    );

    maybeChild.layout(quadrantConstraints, parentUsesSize: true);

    final shrinkWrapWidth = constraints.maxWidth == double.infinity;
    final shrinkWrapHeight = constraints.maxHeight == double.infinity;

    size = constraints.constrain(
      Size(
        shrinkWrapWidth ? maybeChild.size.width : double.infinity,
        shrinkWrapHeight ? maybeChild.size.height : double.infinity,
      ),
    );

    final quadrantOffset = getPositionDependentOffset(
      axisDirection: axisDirection,
      childSize: maybeChild.size,
      margin: resolvedMargin,
      offsetAndTail: offsetAndTailLength,
      size: size,
      target: target,
      targetSize: targetSize,
      scrollPosition: scrollPosition,
    );

    childParentData.offset = quadrantOffset;
    placement.update(axisDirection, target - quadrantOffset);
  }

  /// Constrains where the box is allowed to take space by
  /// conditionally squishing it against an axis.
  ///
  /// If we're in a list, let's account for the space before and after the
  /// viewport so we don't overflow when there's really space.
  BoxConstraints _getQuadrantConstraints(
    BoxConstraints constraints,
    AxisDirection direction,
    ScrollPosition? scrollPosition,
    EdgeInsets margin,
  ) {
    final targetHeightRadius = targetSize.height / 2;
    final targetWidthRadius = targetSize.width / 2;
    final scrollAxis = scrollPosition?.axis;

    switch (direction) {
      case AxisDirection.up:
      case AxisDirection.down:
        final maxWidth = math.max(
          0.0,
          constraints.maxWidth - margin.horizontal,
        );
        final hasVerticalScroll =
            scrollPosition != null && scrollAxis == Axis.vertical;

        if (direction == AxisDirection.up) {
          final heightAvailable = target.dy +
              (hasVerticalScroll ? scrollPosition.extentBefore : 0.0);

          return constraints.copyWith(
            maxWidth: maxWidth,
            maxHeight: math.max(
              0.0,
              heightAvailable -
                  targetHeightRadius -
                  offsetAndTailLength -
                  margin.top,
            ),
          );
        } else {
          final heightAvailable = constraints.maxHeight +
              (hasVerticalScroll ? scrollPosition.extentAfter : 0.0);

          return constraints.copyWith(
            maxWidth: maxWidth,
            maxHeight: math.max(
              0.0,
              heightAvailable -
                  target.dy -
                  targetHeightRadius -
                  offsetAndTailLength -
                  margin.bottom,
            ),
          );
        }
      case AxisDirection.left:
      case AxisDirection.right:
        final maxHeight = math.max(
          0.0,
          constraints.maxHeight - margin.vertical,
        );
        final hasHorizontalScroll =
            scrollPosition != null && scrollAxis == Axis.horizontal;

        if (direction == AxisDirection.left) {
          final widthAvailable = target.dx +
              (hasHorizontalScroll ? scrollPosition.extentBefore : 0.0);

          return constraints.copyWith(
            maxHeight: maxHeight,
            maxWidth: math.max(
              0.0,
              widthAvailable -
                  margin.left -
                  targetWidthRadius -
                  offsetAndTailLength,
            ),
          );
        } else {
          final widthAvailable = constraints.maxWidth +
              (hasHorizontalScroll ? scrollPosition.extentAfter : 0.0);

          return constraints.copyWith(
            maxHeight: maxHeight,
            maxWidth: math.max(
              0.0,
              widthAvailable -
                  target.dx -
                  margin.right -
                  targetWidthRadius -
                  offsetAndTailLength,
            ),
          );
        }
    }
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<EdgeInsetsGeometry>('margin', margin))
      ..add(DiagnosticsProperty<Size>('targetSize', targetSize))
      ..add(DiagnosticsProperty<Offset>('target', target))
      ..add(DoubleProperty('offset', offset))
      ..add(
        EnumProperty<AxisDirection>('preferredDirection', preferredDirection),
      )
      ..add(EnumProperty<AxisDirection>('axisDirection', axisDirection))
      ..add(DoubleProperty('tailLength', tailLength))
      ..add(EnumProperty<TextDirection>('textDirection', textDirection))
      ..add(
        DiagnosticsProperty<ScrollPosition>(
          'scrollPosition',
          scrollPosition,
          defaultValue: null,
        ),
      );
  }
}
