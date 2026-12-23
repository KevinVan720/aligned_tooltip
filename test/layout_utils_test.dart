import 'package:aligned_tooltip/src/utils/get_axis_direction.dart';
import 'package:aligned_tooltip/src/utils/get_position_dependent_offset.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const size = Size(800, 600);
  const targetSize = Size(40, 40);
  const childSize = Size(100, 40);
  const margin = EdgeInsets.all(8);

  group('getAxisDirection', () {
    AxisDirection direction(
      Offset target,
      AxisDirection preferredDirection, {
      Size targetSize = targetSize,
      Size childSize = childSize,
      EdgeInsets margin = margin,
      ScrollPosition? scrollPosition,
    }) {
      return getAxisDirection(
        size: size,
        targetSize: targetSize,
        childSize: childSize,
        target: target,
        preferredDirection: preferredDirection,
        offsetAndTail: 16,
        margin: margin,
        scrollPosition: scrollPosition,
      );
    }

    test('keeps the preferred direction when there is enough space', () {
      for (final preferred in AxisDirection.values) {
        expect(direction(const Offset(400, 300), preferred), preferred);
      }
    });

    test('uses the opposite direction when there is not enough space', () {
      expect(
        direction(const Offset(400, 20), AxisDirection.up),
        AxisDirection.down,
      );
      expect(
        direction(const Offset(400, 580), AxisDirection.down),
        AxisDirection.up,
      );
      expect(
        direction(const Offset(20, 300), AxisDirection.left),
        AxisDirection.right,
      );
      expect(
        direction(const Offset(780, 300), AxisDirection.right),
        AxisDirection.left,
      );
    });

    test('keeps the preferred direction when no side has enough space', () {
      const tall = Size(100, 500);
      expect(
        direction(const Offset(400, 300), AxisDirection.up, childSize: tall),
        AxisDirection.up,
      );
      expect(
        direction(const Offset(400, 300), AxisDirection.down, childSize: tall),
        AxisDirection.down,
      );
    });

    test('uses the opposite direction as soon as a pixel is missing', () {
      const margin = EdgeInsets.fromLTRB(10, 20, 30, 40);
      for (final (preferred, last, step) in const [
        // Half of the target, the tail, the child and the margin.
        (AxisDirection.left, Offset(20 + 16 + 100 + 10, 300), Offset(-1, 0)),
        (AxisDirection.up, Offset(400, 20 + 16 + 40 + 20), Offset(0, -1)),
        (
          AxisDirection.right,
          Offset(800 - 20 - 16 - 100 - 30, 300),
          Offset(1, 0),
        ),
        (
          AxisDirection.down,
          Offset(400, 600 - 20 - 16 - 40 - 40),
          Offset(0, 1),
        ),
      ]) {
        expect(direction(last, preferred, margin: margin), preferred);
        expect(
          direction(last + step, preferred, margin: margin),
          flipAxisDirection(preferred),
        );
      }
    });

    test('uses the other axis if there is no space next to the target', () {
      const margin = EdgeInsets.fromLTRB(10, 20, 30, 40);
      AxisDirection next(Rect target, AxisDirection preferredDirection) =>
          direction(
            target.center,
            preferredDirection,
            targetSize: target.size,
            margin: margin,
          );

      // The target, the margins and the tails fill the screen.
      const wide = Rect.fromLTRB(10 + 16, 280, 800 - 30 - 16, 320);
      const tall = Rect.fromLTRB(380, 20 + 16, 420, 600 - 40 - 16);
      for (final preferred in [AxisDirection.left, AxisDirection.right]) {
        expect(next(wide, preferred), AxisDirection.down);
        // One pixel on one of the sides.
        expect(
          axisDirectionToAxis(
            next(Rect.fromLTRB(wide.left + 1, 280, wide.right, 320), preferred),
          ),
          Axis.horizontal,
        );
        expect(
          axisDirectionToAxis(
            next(Rect.fromLTRB(wide.left, 280, wide.right - 1, 320), preferred),
          ),
          Axis.horizontal,
        );
      }
      for (final preferred in [AxisDirection.up, AxisDirection.down]) {
        expect(next(tall, preferred), AxisDirection.right);
        expect(
          axisDirectionToAxis(
            next(Rect.fromLTRB(380, tall.top + 1, 420, tall.bottom), preferred),
          ),
          Axis.vertical,
        );
        expect(
          axisDirectionToAxis(
            next(Rect.fromLTRB(380, tall.top, 420, tall.bottom - 1), preferred),
          ),
          Axis.vertical,
        );
      }
    });

    test('counts the hidden part of a scroll view as space', () {
      // The target, the margins and the tails fill the screen.
      const wide = Rect.fromLTRB(8 + 16, 280, 800 - 8 - 16, 320);
      const tall = Rect.fromLTRB(380, 8 + 16, 420, 600 - 8 - 16);
      for (final (axis, target, before, after, otherAxis) in const [
        (
          Axis.horizontal,
          wide,
          AxisDirection.left,
          AxisDirection.right,
          AxisDirection.down,
        ),
        (
          Axis.vertical,
          tall,
          AxisDirection.up,
          AxisDirection.down,
          AxisDirection.right,
        ),
      ]) {
        AxisDirection next(
          AxisDirection preferredDirection, {
          Axis? scrollAxis,
          double extentBefore = 0,
          double extentAfter = 0,
        }) {
          return direction(
            target.center,
            preferredDirection,
            targetSize: target.size,
            scrollPosition: _FakePosition(
              scrollAxis ?? axis,
              extentBefore: extentBefore,
              extentAfter: extentAfter,
            ),
          );
        }

        for (final preferred in [before, after]) {
          expect(next(preferred), otherAxis);
          expect(
            next(
              preferred,
              scrollAxis: flipAxis(axis),
              extentBefore: 500,
              extentAfter: 500,
            ),
            otherAxis,
          );
          // Not enough for the child, so it stays on the preferred side.
          expect(next(preferred, extentBefore: 1), preferred);
          expect(next(preferred, extentAfter: 1), preferred);
          // Enough for the child on one of the sides.
          expect(next(preferred, extentBefore: 100), before);
          expect(next(preferred, extentAfter: 100), after);
        }
      }
    });
  });

  group('getPositionDependentOffset', () {
    Offset offset(
      Offset target,
      AxisDirection axisDirection, {
      EdgeInsets margin = margin,
      Size childSize = childSize,
      ScrollPosition? scrollPosition,
    }) {
      return getPositionDependentOffset(
        size: size,
        targetSize: targetSize,
        childSize: childSize,
        target: target,
        axisDirection: axisDirection,
        offsetAndTail: 16,
        margin: margin,
        scrollPosition: scrollPosition,
      );
    }

    test('centers the child on the target', () {
      expect(
        offset(const Offset(400, 300), AxisDirection.down),
        const Offset(350, 336),
      );
      expect(
        offset(const Offset(400, 300), AxisDirection.up),
        const Offset(350, 224),
      );
      expect(
        offset(const Offset(400, 300), AxisDirection.left),
        const Offset(264, 280),
      );
      expect(
        offset(const Offset(400, 300), AxisDirection.right),
        const Offset(436, 280),
      );
    });

    test('keeps the child within the margins', () {
      const margin = EdgeInsets.fromLTRB(10, 20, 30, 40);
      // Horizontally, for vertical directions.
      expect(
        offset(const Offset(0, 300), AxisDirection.down, margin: margin).dx,
        10,
      );
      expect(
        offset(const Offset(800, 300), AxisDirection.down, margin: margin).dx,
        800 - 30 - 100,
      );
      // Vertically, for horizontal directions.
      expect(
        offset(const Offset(400, 0), AxisDirection.right, margin: margin).dy,
        20,
      );
      expect(
        offset(const Offset(400, 600), AxisDirection.right, margin: margin).dy,
        600 - 40 - 40,
      );
      // Next to a target at the edge of the screen.
      expect(
        offset(const Offset(400, 600), AxisDirection.down, margin: margin).dy,
        600 - 40,
      );
      expect(
        offset(const Offset(400, 0), AxisDirection.up, margin: margin).dy,
        20,
      );
      expect(
        offset(const Offset(800, 300), AxisDirection.right, margin: margin).dx,
        800 - 30,
      );
      expect(
        offset(const Offset(0, 300), AxisDirection.left, margin: margin).dx,
        10,
      );
    });

    test('ignores the margins in the direction of a scroll view', () {
      for (final (direction, target, topLeft) in const [
        (AxisDirection.up, Offset(400, 0), Offset(350, -76)),
        (AxisDirection.down, Offset(400, 600), Offset(350, 636)),
        (AxisDirection.left, Offset(0, 300), Offset(-136, 280)),
        (AxisDirection.right, Offset(800, 300), Offset(836, 280)),
      ]) {
        final axis = axisDirectionToAxis(direction);
        expect(
          offset(target, direction, scrollPosition: _FakePosition(axis)),
          topLeft,
        );
        expect(
          offset(
            target,
            direction,
            scrollPosition: _FakePosition(flipAxis(axis)),
          ),
          isNot(topLeft),
        );
      }
    });

    test('centers a child that is larger than the screen', () {
      expect(
        offset(
          const Offset(100, 300),
          AxisDirection.down,
          childSize: const Size(790, 40),
        ).dx,
        // At least the margin, which cuts it off at the end only.
        8,
      );
      expect(
        offset(
          const Offset(400, 100),
          AxisDirection.right,
          childSize: const Size(100, 590),
        ).dy,
        5,
      );
    });

    test('centers the child until it reaches a margin', () {
      const margin = EdgeInsets.fromLTRB(10, 20, 30, 40);
      for (final direction in [AxisDirection.up, AxisDirection.down]) {
        for (final (target, left) in const [
          (59.0, 10.0),
          (61.0, 11.0),
          (400.0, 350.0),
          (719.0, 669.0),
          (721.0, 670.0),
        ]) {
          expect(
            offset(Offset(target, 300), direction, margin: margin).dx,
            left,
          );
        }
      }
      for (final direction in [AxisDirection.left, AxisDirection.right]) {
        for (final (target, top) in const [
          (39.0, 20.0),
          (41.0, 21.0),
          (300.0, 280.0),
          (539.0, 519.0),
          (541.0, 520.0),
        ]) {
          expect(
            offset(Offset(400, target), direction, margin: margin).dy,
            top,
          );
        }
      }
    });
  });
}

class _FakePosition extends Fake implements ScrollPosition {
  _FakePosition(this.axis, {this.extentBefore = 0, this.extentAfter = 0});

  @override
  final Axis axis;

  @override
  final double extentBefore;

  @override
  final double extentAfter;
}
