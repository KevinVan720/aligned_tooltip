import 'package:aligned_tooltip/aligned_tooltip.dart';
import 'package:aligned_tooltip/src/positioned_tooltip.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_utils.dart';

/// Shows a tooltip whose target is placed at [targetTopLeft] in an 800x600
/// screen and returns the global rect of its content.
Future<Rect> showTooltipAt(
  WidgetTester tester, {
  Offset targetTopLeft = const Offset(380, 280),
  Size targetSize = kTargetSize,
  Size contentSize = kContentSize,
  AxisDirection preferredDirection = AxisDirection.down,
  EdgeInsetsGeometry margin = const EdgeInsets.all(8.0),
  double offset = 0.0,
  double tailLength = 16.0,
  TextDirection textDirection = TextDirection.ltr,
}) async {
  final controller = AlignedTooltipController();
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    app(
      topLeft: targetTopLeft,
      AlignedTooltip(
        controller: controller,
        preferredDirection: preferredDirection,
        margin: margin,
        offset: offset,
        tailLength: tailLength,
        textDirection: textDirection,
        content: content(contentSize),
        child: target(targetSize),
      ),
    ),
  );
  controller.showTooltip();
  await tester.pump(Duration.zero);
  await tester.pump(kFadeIn);
  return tester.getRect(contentFinder);
}

void main() {
  group('places the tooltip next to the target', () {
    // The target is 40x40 and centered at (400, 300). The content is 100x40.
    testWidgets('below', (tester) async {
      final rect = await showTooltipAt(tester);
      expect(rect, const Rect.fromLTWH(350, 336, 100, 40));
      // The tail fills the space between the target and the content.
      expect(rect.top - tester.getRect(find.byKey(targetKey)).bottom, 16);
    });

    testWidgets('above', (tester) async {
      final rect = await showTooltipAt(
        tester,
        preferredDirection: AxisDirection.up,
      );
      expect(rect, const Rect.fromLTWH(350, 224, 100, 40));
    });

    testWidgets('left', (tester) async {
      final rect = await showTooltipAt(
        tester,
        preferredDirection: AxisDirection.left,
      );
      expect(rect, const Rect.fromLTWH(264, 280, 100, 40));
    });

    testWidgets('right', (tester) async {
      final rect = await showTooltipAt(
        tester,
        preferredDirection: AxisDirection.right,
      );
      expect(rect, const Rect.fromLTWH(436, 280, 100, 40));
    });
  });

  group('offset and tailLength', () {
    for (final (direction, expected) in [
      (AxisDirection.down, const Rect.fromLTWH(350, 346, 100, 40)),
      (AxisDirection.up, const Rect.fromLTWH(350, 214, 100, 40)),
      (AxisDirection.left, const Rect.fromLTWH(254, 280, 100, 40)),
      (AxisDirection.right, const Rect.fromLTWH(446, 280, 100, 40)),
    ]) {
      testWidgets('offset is added to the tail length ($direction)', (
        tester,
      ) async {
        final rect = await showTooltipAt(
          tester,
          preferredDirection: direction,
          offset: 10,
        );
        expect(rect, expected);
      });
    }

    testWidgets('no tail and no offset', (tester) async {
      final rect = await showTooltipAt(tester, tailLength: 0);
      expect(rect, const Rect.fromLTWH(350, 320, 100, 40));
    });
  });

  group('falls back to the opposite side', () {
    testWidgets('up -> down at the top edge', (tester) async {
      final rect = await showTooltipAt(
        tester,
        targetTopLeft: const Offset(380, 0),
        preferredDirection: AxisDirection.up,
      );
      expect(rect, const Rect.fromLTWH(350, 56, 100, 40));
    });

    testWidgets('down -> up at the bottom edge', (tester) async {
      final rect = await showTooltipAt(
        tester,
        targetTopLeft: const Offset(380, 560),
      );
      expect(rect, const Rect.fromLTWH(350, 504, 100, 40));
    });

    testWidgets('left -> right at the left edge', (tester) async {
      final rect = await showTooltipAt(
        tester,
        targetTopLeft: const Offset(0, 280),
        preferredDirection: AxisDirection.left,
      );
      expect(rect, const Rect.fromLTWH(56, 280, 100, 40));
    });

    testWidgets('right -> left at the right edge', (tester) async {
      final rect = await showTooltipAt(
        tester,
        targetTopLeft: const Offset(760, 280),
        preferredDirection: AxisDirection.right,
      );
      expect(rect, const Rect.fromLTWH(644, 280, 100, 40));
    });

    testWidgets(
      'keeps the preferred side and shrinks the content when neither fits',
      (tester) async {
        final below = await showTooltipAt(
          tester,
          contentSize: const Size(100, 400),
        );
        // 600 - 300 (target center) - 20 (half target) - 16 (tail) - 8 (margin)
        expect(below, const Rect.fromLTWH(350, 336, 100, 256));

        final above = await showTooltipAt(
          tester,
          contentSize: const Size(100, 400),
          preferredDirection: AxisDirection.up,
        );
        expect(above, const Rect.fromLTWH(350, 8, 100, 256));
      },
    );
  });

  group('stays within the margin near screen edges', () {
    testWidgets('below, at the left edge', (tester) async {
      final rect = await showTooltipAt(
        tester,
        targetTopLeft: const Offset(0, 280),
      );
      expect(rect, const Rect.fromLTWH(8, 336, 100, 40));
    });

    testWidgets('below, at the right edge', (tester) async {
      final rect = await showTooltipAt(
        tester,
        targetTopLeft: const Offset(760, 280),
      );
      expect(rect, const Rect.fromLTWH(692, 336, 100, 40));
    });

    testWidgets('right, at the top edge', (tester) async {
      final rect = await showTooltipAt(
        tester,
        targetTopLeft: const Offset(380, 0),
        preferredDirection: AxisDirection.right,
      );
      expect(rect, const Rect.fromLTWH(436, 8, 100, 40));
    });

    testWidgets('right, close to the top edge', (tester) async {
      final rect = await showTooltipAt(
        tester,
        targetTopLeft: const Offset(380, 5),
        preferredDirection: AxisDirection.right,
      );
      expect(rect, const Rect.fromLTWH(436, 8, 100, 40));
    });

    testWidgets('left, close to the bottom edge', (tester) async {
      final rect = await showTooltipAt(
        tester,
        targetTopLeft: const Offset(380, 554),
        preferredDirection: AxisDirection.left,
      );
      expect(rect, const Rect.fromLTWH(264, 552, 100, 40));
    });

    testWidgets('content wider than the screen is constrained', (tester) async {
      final rect = await showTooltipAt(
        tester,
        contentSize: const Size(900, 40),
      );
      expect(rect, const Rect.fromLTWH(8, 336, 784, 40));
    });

    for (final (direction, rect) in const [
      (AxisDirection.down, Rect.fromLTRB(8, 336, 792, 592)),
      (AxisDirection.up, Rect.fromLTRB(8, 8, 792, 264)),
      (AxisDirection.left, Rect.fromLTRB(8, 8, 364, 592)),
      (AxisDirection.right, Rect.fromLTRB(436, 8, 792, 592)),
    ]) {
      testWidgets('content that is too large fills the space on its side '
          '(${direction.name})', (tester) async {
        expect(
          await showTooltipAt(
            tester,
            preferredDirection: direction,
            contentSize: const Size(900, 900),
          ),
          rect,
        );
      });
    }

    testWidgets('asymmetric margins', (tester) async {
      const margin = EdgeInsets.fromLTRB(30, 8, 4, 8);
      final right = await showTooltipAt(
        tester,
        targetTopLeft: const Offset(760, 280),
        margin: margin,
      );
      expect(right, const Rect.fromLTWH(696, 336, 100, 40));

      final left = await showTooltipAt(
        tester,
        targetTopLeft: const Offset(0, 280),
        margin: margin,
      );
      expect(left, const Rect.fromLTWH(30, 336, 100, 40));
    });

    testWidgets('directional margins are resolved with textDirection', (
      tester,
    ) async {
      const margin = EdgeInsetsDirectional.fromSTEB(30, 8, 4, 8);
      final rect = await showTooltipAt(
        tester,
        targetTopLeft: const Offset(0, 280),
        margin: margin,
        textDirection: TextDirection.rtl,
      );
      expect(rect, const Rect.fromLTWH(4, 336, 100, 40));
    });
  });

  testWidgets('paints the bubble and the tail', (tester) async {
    await showTooltipAt(tester);
    final renderObject = tester.renderObject(find.byType(PositionedTooltip));
    expect(
      renderObject,
      paints
        ..shadow()
        ..path(
          includes: const [
            // Inside the bubble.
            Offset(355, 340),
            // Inside the tail, between the target and the bubble.
            Offset(400, 330),
          ],
          excludes: const [
            // Next to the tail.
            Offset(380, 330),
            Offset(420, 330),
            // Above the tip of the tail.
            Offset(400, 318),
          ],
        ),
    );
  });

  testWidgets('follows the target when it moves', (tester) async {
    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);
    final controller = AlignedTooltipController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ListView(
          controller: scrollController,
          children: [
            const SizedBox(height: 280),
            Center(
              child: AlignedTooltip(
                controller: controller,
                content: content(),
                child: target(),
              ),
            ),
            const SizedBox(height: 1000),
          ],
        ),
      ),
    );
    controller.showTooltip();
    await tester.pump(Duration.zero);
    await tester.pump(kFadeIn);
    expect(
      tester.getRect(contentFinder),
      const Rect.fromLTWH(350, 336, 100, 40),
    );

    scrollController.jumpTo(100);
    await tester.pump();
    expect(
      tester.getRect(contentFinder),
      const Rect.fromLTWH(350, 236, 100, 40),
    );
  });

  group('with a scrollController', () {
    Future<Rect> showInList(
      WidgetTester tester, {
      required bool passScrollController,
    }) async {
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      final controller = AlignedTooltipController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: ListView(
            controller: scrollController,
            children: [
              const SizedBox(height: 500),
              Center(
                child: AlignedTooltip(
                  controller: controller,
                  scrollController: passScrollController
                      ? scrollController
                      : null,
                  content: content(const Size(100, 550)),
                  child: target(),
                ),
              ),
              const SizedBox(height: 1000),
            ],
          ),
        ),
      );
      controller.showTooltip();
      await tester.pump(Duration.zero);
      await tester.pump(kFadeIn);
      return tester.getRect(contentFinder);
    }

    testWidgets('without it the content is constrained to the screen', (
      tester,
    ) async {
      final rect = await showInList(tester, passScrollController: false);
      // 600 - 520 (target center) - 20 (half target) - 16 (tail) - 8 (margin)
      expect(rect, const Rect.fromLTWH(350, 556, 100, 36));
    });

    testWidgets('with it the content may use the scrollable space', (
      tester,
    ) async {
      final rect = await showInList(tester, passScrollController: true);
      expect(rect, const Rect.fromLTWH(350, 556, 100, 550));
    });
  });

  testWidgets('positions the tooltip relative to the screen', (tester) async {
    final controller = AlignedTooltipController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(),
          body: Stack(
            children: [
              Positioned(
                left: 380,
                top: 224,
                child: AlignedTooltip(
                  controller: controller,
                  content: content(),
                  child: target(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(
      tester.getRect(find.byKey(targetKey)),
      const Rect.fromLTWH(380, 280, 40, 40),
    );

    controller.showTooltip();
    await tester.pump(Duration.zero);
    await tester.pump(kFadeIn);
    expect(
      tester.getRect(contentFinder),
      const Rect.fromLTWH(350, 336, 100, 40),
    );
  });

  testWidgets('list tile targets', (tester) async {
    final controller = AlignedTooltipController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: ListView(
            children: [
              AlignedTooltip(
                controller: controller,
                content: content(),
                child: const ListTile(title: Text('tile')),
              ),
            ],
          ),
        ),
      ),
    );
    controller.showTooltip();
    await tester.pump(Duration.zero);
    await tester.pump(kFadeIn);
    expect(tester.takeException(), isNull);
    final tile = tester.getRect(find.byType(ListTile));
    final rect = tester.getRect(contentFinder);
    expect(rect.top, tile.bottom + 16);
    expect(rect.center.dx, tile.center.dx);
  });

  group('in an overlay that does not fill the screen', () {
    /// Shows the tooltip of a target centered at [center] in a nested
    /// navigator that starts at (300, 100) and fills the rest of the screen.
    Future<Rect> showInNestedNavigator(
      WidgetTester tester, {
      required Offset center,
      AxisDirection preferredDirection = AxisDirection.down,
    }) async {
      final controller = AlignedTooltipController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Padding(
            padding: const EdgeInsets.only(left: 300, top: 100),
            child: Navigator(
              key: UniqueKey(),
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => Stack(
                  children: [
                    Positioned(
                      left: center.dx - 320,
                      top: center.dy - 120,
                      child: AlignedTooltip(
                        controller: controller,
                        preferredDirection: preferredDirection,
                        content: content(),
                        child: target(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.byKey(targetKey)), center);
      controller.showTooltip();
      await tester.pump(Duration.zero);
      await tester.pump(kFadeIn);
      return tester.getRect(contentFinder);
    }

    testWidgets('the tooltip is centered on the target', (tester) async {
      final rect = await showInNestedNavigator(
        tester,
        center: const Offset(700, 300),
      );
      expect(rect, const Rect.fromLTWH(650, 336, 100, 40));
    });

    testWidgets('the tooltip stays within the overlay', (tester) async {
      final left = await showInNestedNavigator(
        tester,
        center: const Offset(330, 300),
      );
      expect(left, const Rect.fromLTWH(308, 336, 100, 40));
    });

    testWidgets('the side is chosen with the space of the overlay', (
      tester,
    ) async {
      // There is enough space on the screen, but not in the overlay.
      final above = await showInNestedNavigator(
        tester,
        center: const Offset(500, 150),
        preferredDirection: AxisDirection.up,
      );
      expect(above.top, 150 + 20 + 16);

      // The other way around: there is enough space in the overlay.
      final below = await showInNestedNavigator(
        tester,
        center: const Offset(500, 500),
      );
      expect(below.top, 500 + 20 + 16);
    });
  });

  group('uses the actual size of the target', () {
    /// Shows a tooltip above or below a [child] that is 200 wide.
    Future<(Rect, Rect)> showNextTo(
      WidgetTester tester,
      Widget child, {
      AxisDirection preferredDirection = AxisDirection.down,
    }) async {
      final controller = AlignedTooltipController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: Center(
              child: SizedBox(
                width: 200,
                child: AlignedTooltip(
                  controller: controller,
                  preferredDirection: preferredDirection,
                  content: content(),
                  child: KeyedSubtree(key: targetKey, child: child),
                ),
              ),
            ),
          ),
        ),
      );
      controller.showTooltip();
      await tester.pump(Duration.zero);
      await tester.pump(kFadeIn);
      expect(tester.takeException(), isNull);
      return (
        tester.getRect(find.byKey(targetKey)),
        tester.getRect(contentFinder),
      );
    }

    testWidgets('text that wraps', (tester) async {
      const text = Text('A sentence that needs several lines in this width');
      final (target, below) = await showNextTo(tester, text);
      expect(target.height, greaterThan(40));
      expect(below.top, moreOrLessEquals(target.bottom + 16));

      final (_, above) = await showNextTo(
        tester,
        text,
        preferredDirection: AxisDirection.up,
      );
      expect(above.bottom, moreOrLessEquals(target.top - 16));

      final (_, right) = await showNextTo(
        tester,
        text,
        preferredDirection: AxisDirection.right,
      );
      expect(right.left, moreOrLessEquals(target.right + 16));
    });

    for (final (name, child) in <(String, Widget)>[
      (
        'a row with an Expanded',
        const Row(children: [Expanded(child: SizedBox(height: 40))]),
      ),
      (
        'a LayoutBuilder',
        LayoutBuilder(builder: (_, _) => const SizedBox(height: 40)),
      ),
      ('a text field', const TextField()),
      ('an infinite width', const SizedBox(width: double.infinity, height: 40)),
    ]) {
      testWidgets(name, (tester) async {
        for (final direction in AxisDirection.values) {
          final (target, rect) = await showNextTo(
            tester,
            child,
            preferredDirection: direction,
          );
          switch (direction) {
            case AxisDirection.down:
              expect(rect.top, target.bottom + 16);
            case AxisDirection.up:
              expect(rect.bottom, target.top - 16);
            case AxisDirection.left:
              expect(rect.right, target.left - 16);
            case AxisDirection.right:
              expect(rect.left, target.right + 16);
          }
        }
      });
    }
  });

  group('without any space along the preferred axis', () {
    testWidgets('uses the other axis', (tester) async {
      for (final direction in [AxisDirection.left, AxisDirection.right]) {
        final wide = await showTooltipAt(
          tester,
          targetTopLeft: const Offset(10, 280),
          targetSize: const Size(780, 40),
          preferredDirection: direction,
        );
        expect(tester.takeException(), isNull);
        expect(wide, const Rect.fromLTWH(350, 336, 100, 40));
      }

      for (final direction in [AxisDirection.up, AxisDirection.down]) {
        final tall = await showTooltipAt(
          tester,
          targetTopLeft: const Offset(300, 10),
          targetSize: const Size(200, 580),
          preferredDirection: direction,
        );
        expect(tester.takeException(), isNull);
        expect(tall, const Rect.fromLTWH(516, 280, 100, 40));
      }
    });

    testWidgets('does not throw if there is none on the other axis either', (
      tester,
    ) async {
      for (final direction in AxisDirection.values) {
        final rect = await showTooltipAt(
          tester,
          targetTopLeft: const Offset(5, 5),
          targetSize: const Size(790, 590),
          preferredDirection: direction,
        );
        expect(tester.takeException(), isNull);
        expect(rect.isEmpty, isTrue);
      }
    });
  });

  testWidgets('fractional sizes and offsets', (tester) async {
    for (final direction in AxisDirection.values) {
      for (var i = 0; i < 20; i++) {
        await showTooltipAt(
          tester,
          targetTopLeft: Offset(300 + i * 0.37, 200 + i * 0.37),
          targetSize: const Size(33.3, 21.7),
          preferredDirection: direction,
          offset: 0.1 * i,
          tailLength: 10.1,
        );
        expect(tester.takeException(), isNull);
      }
    }
  });
}
