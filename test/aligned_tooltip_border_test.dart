import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:aligned_tooltip/aligned_tooltip.dart';
import 'package:aligned_tooltip/src/tooltip_bubble.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'test_utils.dart';

/// Tests of [AlignedTooltip.borderSide]. They look at the painted pixels,
/// because the outline is a combination of the bubble and the tail.
void main() {
  const background = Color(0xFF00FF00);
  const borderColor = Color(0xFFFF0000);
  const page = Color(0xFFFFFFFF);
  const border = BorderSide(color: borderColor, width: 4);

  late AlignedTooltipController controller;

  setUp(() => controller = AlignedTooltipController());
  tearDown(() => controller.dispose());

  Widget build({
    AxisDirection direction = AxisDirection.down,
    BorderSide borderSide = border,
    BorderRadius borderRadius = BorderRadius.zero,
    double tailLength = 16,
    TailBuilder tailBuilder = AlignedTooltipInterface.defaultTailBuilder,
    Widget? tooltipContent,
  }) {
    return RepaintBoundary(
      child: ColoredBox(
        color: page,
        child: app(
          AlignedTooltip(
            controller: controller,
            preferredDirection: direction,
            backgroundColor: background,
            borderSide: borderSide,
            borderRadius: borderRadius,
            tailLength: tailLength,
            tailBuilder: tailBuilder,
            elevation: 0,
            content: tooltipContent ?? content(),
            child: target(),
          ),
        ),
      ),
    );
  }

  Future<void> show(WidgetTester tester, Widget widget) async {
    await tester.pumpWidget(widget);
    controller.showTooltip();
    await tester.pump(Duration.zero);
    await tester.pump(kFadeIn);
  }

  /// Renders the screen, and returns a function that reads the color of the
  /// pixel at a global position.
  Future<Color Function(Offset)> capture(WidgetTester tester) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byType(RepaintBoundary).first,
    );
    late ByteData bytes;
    late int width;
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      width = image.width;
      bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      image.dispose();
    });
    return (Offset position) {
      final index = 4 * (position.dy.floor() * width + position.dx.floor());
      return Color.fromARGB(
        bytes.getUint8(index + 3),
        bytes.getUint8(index),
        bytes.getUint8(index + 1),
        bytes.getUint8(index + 2),
      );
    };
  }

  /// The global position at a [depth] from the target, which is where the tip
  /// of the tail is, and [along] the side of the target from its center.
  Offset at(AxisDirection direction, double along, double depth) {
    return switch (direction) {
      AxisDirection.down => Offset(400 + along, 320 + depth),
      AxisDirection.up => Offset(400 + along, 280 - depth),
      AxisDirection.right => Offset(420 + depth, 300 + along),
      AxisDirection.left => Offset(380 - depth, 300 + along),
    };
  }

  for (final direction in AxisDirection.values) {
    testWidgets('surrounds the bubble and its tail (${direction.name})', (
      tester,
    ) async {
      await show(tester, build(direction: direction));
      final colorAt = await capture(tester);
      void check(double along, double depth, Color color) {
        expect(
          colorAt(at(direction, along, depth)),
          color,
          reason: 'along $along, depth $depth',
        );
      }

      // The sides of the tail, which is 16 long and 32 wide.
      check(-9.5, 11, borderColor);
      check(9.5, 11, borderColor);
      // The side of the bubble next to the tail.
      check(-18, 18, borderColor);
      check(18, 18, borderColor);
      // Not where the tail meets the bubble.
      for (final along in <double>[-6, 0, 6]) {
        for (final depth in <double>[14, 15, 16, 17, 18]) {
          check(along, depth, background);
        }
      }
      // The border is inside of the edge.
      check(-14, 8, page);
      check(14, 8, page);

      final rect = tester.getRect(contentFinder);
      final farSide =
          direction == AxisDirection.up || direction == AxisDirection.left
              ? rect.topLeft + const Offset(2, 2)
              : rect.bottomRight - const Offset(2, 2);
      expect(colorAt(farSide), borderColor);
      expect(colorAt(rect.center), background);
    });
  }

  testWidgets('follows the borderRadius', (tester) async {
    await show(tester, build(borderRadius: BorderRadius.circular(12)));
    final colorAt = await capture(tester);
    final corner = tester.getRect(contentFinder).bottomLeft;
    expect(colorAt(corner + const Offset(1, -1)), page);
    // On the diagonal, the corner starts at 12 - 12 / sqrt(2) = 3.5.
    expect(colorAt(corner + const Offset(5, -5)), borderColor);
    expect(colorAt(corner + const Offset(9, -9)), background);
  });

  testWidgets('follows the tailBuilder', (tester) async {
    await show(
      tester,
      build(tailBuilder: AlignedTooltipInterface.defaultBezierTailBuilder),
    );
    final colorAt = await capture(tester);
    // Inside the triangular tail, but next to the curved one.
    expect(colorAt(const Offset(394, 329)), page);
    expect(colorAt(const Offset(400, 328)), borderColor);
    expect(colorAt(const Offset(400, 340)), background);
  });

  testWidgets('is not interrupted without a tail', (tester) async {
    await show(tester, build(tailLength: 0));
    final colorAt = await capture(tester);
    final rect = tester.getRect(contentFinder);
    for (double x = rect.left + 1; x < rect.right; x += 3) {
      expect(colorAt(Offset(x, rect.top + 1)), borderColor);
      expect(colorAt(Offset(x, rect.bottom - 1)), borderColor);
    }
  });

  testWidgets('surrounds a bubble that is too small for a tail', (
    tester,
  ) async {
    // The corners are larger than the bubble.
    await show(tester, build(borderRadius: BorderRadius.circular(60)));
    final colorAt = await capture(tester);
    final rect = tester.getRect(contentFinder);
    expect(colorAt(rect.topCenter + const Offset(0, 1)), borderColor);
    expect(colorAt(rect.center), background);
    expect(colorAt(const Offset(400, 330)), page);
    expect(colorAt(const Offset(1, 1)), page);
  });

  testWidgets('is above the content, and does not change its size', (
    tester,
  ) async {
    const contentColor = Color(0xFF0000FF);
    await show(
      tester,
      build(
        tooltipContent: ColoredBox(color: contentColor, child: content()),
      ),
    );
    final rect = tester.getRect(contentFinder);
    expect(rect, const Rect.fromLTWH(350, 336, 100, 40));
    final colorAt = await capture(tester);
    expect(colorAt(rect.centerLeft + const Offset(2, 0)), borderColor);
    expect(colorAt(rect.centerLeft + const Offset(6, 0)), contentColor);
  });

  testWidgets('is not painted by default', (tester) async {
    await show(
      tester,
      app(
        AlignedTooltip(
          controller: controller,
          content: content(),
          child: target(),
        ),
      ),
    );
    final bubble = tester.renderObject(find.byType(TooltipBubble));
    expect(bubble, paintsExactlyCountTimes(#drawPath, 1));
    expect(bubble, isNot(paints..clipPath()));
  });

  testWidgets('a border with a width of 0 is a hairline', (tester) async {
    await show(
      tester,
      build(borderSide: const BorderSide(color: borderColor, width: 0)),
    );
    expect(
      tester.renderObject(find.byType(TooltipBubble)),
      paints
        ..path(color: background)
        ..path(color: borderColor, strokeWidth: 0, style: PaintingStyle.stroke),
    );
    final colorAt = await capture(tester);
    // Not where the tail meets the bubble.
    expect(colorAt(const Offset(400, 336)), background);
  });

  testWidgets('a border with a width of 1 stays inside of the bubble', (
    tester,
  ) async {
    await show(
      tester,
      build(borderSide: const BorderSide(color: borderColor)),
    );
    final colorAt = await capture(tester);
    expect(colorAt(const Offset(349, 356)), page);
    expect(colorAt(const Offset(350, 356)), borderColor);
    expect(colorAt(const Offset(351, 356)), background);
  });

  testWidgets('can be changed while the tooltip is open', (tester) async {
    await show(tester, build(borderSide: BorderSide.none));
    final bubble = tester.renderObject(find.byType(TooltipBubble));
    expect(bubble, paintsExactlyCountTimes(#drawPath, 1));

    await tester.pumpWidget(build());
    await tester.pump();
    expect(bubble, paintsExactlyCountTimes(#drawPath, 2));
    expect(
      bubble.toStringDeep(),
      contains('borderSide: ${border.toStringShort()}'),
    );
  });

  testWidgets('can be used in an AlignedTooltipArea', (tester) async {
    await show(
      tester,
      MaterialApp(
        home: AlignedTooltipArea(
          builder: (context, tooltip, scrim) => Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: AlignedTooltipEntry(
                  controller: controller,
                  borderSide: border,
                  content: content(),
                  child: target(),
                ),
              ),
              scrim,
              tooltip,
            ],
          ),
        ),
      ),
    );
    expect(
      tester.widget<TooltipBubble>(find.byType(TooltipBubble)).borderSide,
      border,
    );
  });
}
