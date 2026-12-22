import 'package:flutter/widgets.dart';

/// Returns the side of the target to place a child of [childSize] on.
///
/// This is [preferredDirection] if the child fits there or does not fit on the
/// opposite side either, and the opposite side otherwise. If there is no space
/// at all on both sides, the other axis is used.
AxisDirection getAxisDirection({
  required Size size,
  required Size targetSize,
  required Size childSize,
  required Offset target,
  required AxisDirection preferredDirection,

  // The offset plus the length of the tail.
  required double offsetAndTail,
  required EdgeInsets margin,
  required ScrollPosition? scrollPosition,
}) {
  // Whether there is any space for the child on one of the sides of [axis].
  bool hasSpaceAlong(Axis axis) {
    final (
      extent,
      targetCenter,
      targetExtent,
      marginBefore,
      marginAfter,
    ) = switch (axis) {
      Axis.horizontal => (
        size.width,
        target.dx,
        targetSize.width,
        margin.left,
        margin.right,
      ),
      Axis.vertical => (
        size.height,
        target.dy,
        targetSize.height,
        margin.top,
        margin.bottom,
      ),
    };
    final before =
        targetCenter - targetExtent / 2 - marginBefore - offsetAndTail;
    final after =
        extent - targetCenter - targetExtent / 2 - marginAfter - offsetAndTail;

    if (before > 0 || after > 0) {
      return true;
    }
    return scrollPosition != null &&
        scrollPosition.axis == axis &&
        (before + scrollPosition.extentBefore > 0 ||
            after + scrollPosition.extentAfter > 0);
  }

  final preferredAxis = axisDirectionToAxis(preferredDirection);
  if (!hasSpaceAlong(preferredAxis) && hasSpaceAlong(flipAxis(preferredAxis))) {
    return getAxisDirection(
      size: size,
      targetSize: targetSize,
      childSize: childSize,
      target: target,
      preferredDirection: preferredAxis == Axis.horizontal
          ? AxisDirection.down
          : AxisDirection.right,
      offsetAndTail: offsetAndTail,
      margin: margin,
      scrollPosition: scrollPosition,
    );
  }

  switch (preferredDirection) {
    case AxisDirection.left:
    case AxisDirection.right:
      final preferLeft = preferredDirection == AxisDirection.left;
      final childAndOffsetWidth = offsetAndTail + childSize.width;
      final targetWidthRadius = targetSize.width / 2;
      final rightTargetEdge = target.dx + targetWidthRadius;
      final leftTargetEdge = target.dx - targetWidthRadius;
      final spaceAvailableLeft = leftTargetEdge - margin.left;
      final spaceAvailableRight = size.width - rightTargetEdge - margin.right;

      // LTE = leftTargetEdge
      // |margin.L          child+offset            LTE                        |
      var fitsLeft = spaceAvailableLeft >= childAndOffsetWidth;

      //                                   size.width
      // |              RTE                      child+offset          margin.R|
      var fitsRight = spaceAvailableRight >= childAndOffsetWidth;

      // If it does not fit on either side, count the hidden part of the scroll
      // view as well.
      if (!fitsLeft &&
          !fitsRight &&
          scrollPosition != null &&
          scrollPosition.axis == Axis.horizontal) {
        fitsLeft =
            spaceAvailableLeft + scrollPosition.extentBefore >=
            childAndOffsetWidth;
        fitsRight =
            spaceAvailableRight + scrollPosition.extentAfter >=
            childAndOffsetWidth;
      }

      final tooltipLeft = preferLeft
          ? fitsLeft || !fitsRight
          : !(fitsRight || !fitsLeft);

      return tooltipLeft ? AxisDirection.left : AxisDirection.right;

    case AxisDirection.up:
    case AxisDirection.down:
      final preferAbove = preferredDirection == AxisDirection.up;
      final childAndOffsetHeight = offsetAndTail + childSize.height;
      final targetHeightRadius = targetSize.height / 2;
      final bottomTargetEdge = target.dy + targetHeightRadius;
      final topTargetEdge = target.dy - targetHeightRadius;
      final spaceAvailableAbove = topTargetEdge - margin.top;
      final spaceAvailableBelow =
          size.height - bottomTargetEdge - margin.bottom;

      var fitsAbove = spaceAvailableAbove >= childAndOffsetHeight;
      var fitsBelow = spaceAvailableBelow >= childAndOffsetHeight;

      if (!fitsAbove &&
          !fitsBelow &&
          scrollPosition != null &&
          scrollPosition.axis == Axis.vertical) {
        fitsBelow =
            spaceAvailableBelow + scrollPosition.extentAfter >=
            childAndOffsetHeight;
        fitsAbove =
            spaceAvailableAbove + scrollPosition.extentBefore >=
            childAndOffsetHeight;
      }

      final tooltipAbove = preferAbove
          ? fitsAbove || !fitsBelow
          : !(fitsBelow || !fitsAbove);

      return tooltipAbove ? AxisDirection.up : AxisDirection.down;
  }
}
