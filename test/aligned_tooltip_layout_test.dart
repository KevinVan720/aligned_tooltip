import 'package:aligned_tooltip/aligned_tooltip.dart';
import 'package:aligned_tooltip/src/positioned_tooltip.dart';
import 'package:aligned_tooltip/src/tooltip_bubble.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_utils.dart';

/// Tests of content without an intrinsic size, of the scroll controller and of
/// custom transitions.
void main() {
  late AlignedTooltipController controller;

  setUp(() => controller = AlignedTooltipController());
  tearDown(() => controller.dispose());

  Future<void> show(WidgetTester tester) async {
    controller.showTooltip();
    await tester.pump(Duration.zero);
    await tester.pump(kFadeIn);
  }

  /// A tooltip in an [AlignedTooltipArea] that fills the screen.
  Widget areaApp(Widget entry, {Offset topLeft = const Offset(380, 280)}) {
    return MaterialApp(
      home: AlignedTooltipArea(
        builder: (context, tooltip, scrim) => Stack(
          fit: StackFit.expand,
          children: [
            Stack(
              children: [
                Positioned(left: topLeft.dx, top: topLeft.dy, child: entry),
              ],
            ),
            scrim,
            tooltip,
          ],
        ),
      ),
    );
  }

  group('content that contains a', () {
    Widget layoutBuilder(Size size) {
      return LayoutBuilder(
        builder: (context, constraints) =>
            SizedBox.fromSize(key: contentKey, size: size),
      );
    }

    testWidgets('LayoutBuilder is placed on the preferred side', (
      tester,
    ) async {
      const expected = {
        AxisDirection.up: Rect.fromLTWH(350, 224, 100, 40),
        AxisDirection.down: Rect.fromLTWH(350, 336, 100, 40),
        AxisDirection.left: Rect.fromLTWH(264, 280, 100, 40),
        AxisDirection.right: Rect.fromLTWH(436, 280, 100, 40),
      };

      for (final MapEntry(key: direction, value: rect) in expected.entries) {
        await tester.pumpWidget(
          app(
            AlignedTooltip(
              controller: controller,
              preferredDirection: direction,
              content: layoutBuilder(kContentSize),
              child: target(),
            ),
          ),
        );
        await show(tester);
        expect(tester.takeException(), isNull);
        expect(tester.getRect(contentFinder), rect);
      }
    });

    testWidgets('LayoutBuilder goes to the side it fits on', (tester) async {
      // There is space for 236 pixels above and for 276 below the target.
      Widget build(double height) {
        return app(
          topLeft: const Offset(380, 260),
          AlignedTooltip(
            controller: controller,
            preferredDirection: AxisDirection.up,
            content: layoutBuilder(Size(100, height)),
            child: target(),
          ),
        );
      }

      await tester.pumpWidget(build(236));
      await show(tester);
      expect(
        tester.getRect(contentFinder),
        const Rect.fromLTWH(350, 8, 100, 236),
      );

      // The content grows while the tooltip is open.
      await tester.pumpWidget(build(237));
      await tester.pump();
      expect(
        tester.getRect(contentFinder),
        const Rect.fromLTWH(350, 316, 100, 237),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('LayoutBuilder gets the space of its side', (tester) async {
      BoxConstraints? last;
      await tester.pumpWidget(
        app(
          topLeft: const Offset(380, 260),
          AlignedTooltip(
            controller: controller,
            preferredDirection: AxisDirection.up,
            content: LayoutBuilder(
              builder: (context, constraints) {
                last = constraints;
                return content();
              },
            ),
            child: target(),
          ),
        ),
      );
      await show(tester);
      expect(last, const BoxConstraints(maxWidth: 784, maxHeight: 236));
    });

    testWidgets('LayoutBuilder works in an area', (tester) async {
      await tester.pumpWidget(
        areaApp(
          topLeft: const Offset(380, 20),
          AlignedTooltipEntry(
            controller: controller,
            preferredDirection: AxisDirection.up,
            content: layoutBuilder(kContentSize),
            child: target(),
          ),
        ),
      );
      await show(tester);
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(contentFinder),
        const Rect.fromLTWH(350, 76, 100, 40),
      );
    });

    testWidgets('list that shrink wraps', (tester) async {
      await tester.pumpWidget(
        app(
          AlignedTooltip(
            controller: controller,
            isModal: true,
            content: SizedBox(
              width: 200,
              child: ListView(
                key: contentKey,
                shrinkWrap: true,
                children: List.generate(3, (_) => const SizedBox(height: 30)),
              ),
            ),
            child: target(),
          ),
        ),
      );
      await show(tester);
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(contentFinder),
        const Rect.fromLTWH(300, 336, 200, 90),
      );
    });

    testWidgets('list that can be scrolled', (tester) async {
      await tester.pumpWidget(
        app(
          AlignedTooltip(
            controller: controller,
            isModal: true,
            content: SizedBox(
              height: 120,
              child: ListView(
                key: contentKey,
                children: List.generate(
                  20,
                  (index) => SizedBox(height: 40, child: Text('Item $index')),
                ),
              ),
            ),
            child: target(),
          ),
        ),
      );
      await show(tester);
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(contentFinder),
        const Rect.fromLTWH(8, 336, 784, 120),
      );

      await tester.drag(contentFinder, const Offset(0, -200));
      await tester.pump();
      expect(find.text('Item 0'), findsNothing);
      expect(find.text('Item 6'), findsOneWidget);
    });
  });

  group('a scrollController', () {
    late ScrollController scrollController;

    setUp(() => scrollController = ScrollController());
    tearDown(() => scrollController.dispose());

    Widget tooltip({
      Size size = kContentSize,
      AxisDirection direction = AxisDirection.down,
    }) {
      return AlignedTooltip(
        controller: controller,
        scrollController: scrollController,
        preferredDirection: direction,
        content: content(size),
        child: target(),
      );
    }

    testWidgets('that is not attached is ignored', (tester) async {
      await tester.pumpWidget(app(tooltip()));
      await show(tester);
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(contentFinder),
        const Rect.fromLTWH(350, 336, 100, 40),
      );
    });

    testWidgets('that is attached to several scroll views is ignored', (
      tester,
    ) async {
      Widget list() {
        return Expanded(
          child: ListView(
            controller: scrollController,
            children: const [SizedBox(height: 1000)],
          ),
        );
      }

      await tester.pumpWidget(
        MaterialApp(
          home: Stack(
            children: [
              Row(children: [list(), list()]),
              Positioned(
                left: 380,
                top: 500,
                child: tooltip(size: const Size(100, 550)),
              ),
            ],
          ),
        ),
      );
      await show(tester);
      expect(tester.takeException(), isNull);
      expect(tester.getRect(contentFinder).height, 36);
    });

    testWidgets('gives space to a target that fills the screen', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ListView(
            controller: scrollController,
            children: [
              AlignedTooltip(
                controller: controller,
                scrollController: scrollController,
                content: content(),
                child: target(const Size(800, 600)),
              ),
              const SizedBox(height: 1000),
            ],
          ),
        ),
      );
      await show(tester);
      // Below the target, where the user can scroll to.
      expect(
        tester.getRect(contentFinder),
        const Rect.fromLTWH(350, 616, 100, 40),
      );
    });

    testWidgets('of a horizontal list gives space on both sides', (
      tester,
    ) async {
      Widget build(AxisDirection direction) {
        return MaterialApp(
          home: ListView(
            controller: scrollController,
            scrollDirection: Axis.horizontal,
            children: [
              const SizedBox(width: 700),
              Center(
                child: tooltip(size: const Size(500, 40), direction: direction),
              ),
              const SizedBox(width: 1000),
            ],
          ),
        );
      }

      // Hidden space on the right, and none on the left.
      await tester.pumpWidget(build(AxisDirection.right));
      await show(tester);
      expect(
        tester.getRect(contentFinder),
        const Rect.fromLTWH(184, 280, 500, 40),
        reason: 'it fits on the left without the hidden space',
      );

      controller.hideTooltip(immediately: true);
      await tester.pump(kFadeOut);
      scrollController.jumpTo(400);
      await tester.pump();

      // The target is now at 300: neither side has space for the content on the
      // screen, but both have with the hidden space.
      await show(tester);
      expect(
        tester.getRect(contentFinder),
        const Rect.fromLTWH(356, 280, 500, 40),
      );

      await tester.pumpWidget(build(AxisDirection.left));
      await tester.pump();
      expect(
        tester.getRect(contentFinder),
        const Rect.fromLTWH(-216, 280, 500, 40),
      );
    });
  });

  group('the animatedTransitionBuilder', () {
    Widget build(
      AnimatedTransitionBuilder transition, {
      bool area = false,
      TailBuilder tailBuilder = AlignedTooltipInterface.defaultTailBuilder,
    }) {
      if (area) {
        return areaApp(
          AlignedTooltipEntry(
            controller: controller,
            animatedTransitionBuilder: transition,
            curve: Curves.linear,
            content: content(),
            child: target(),
          ),
        );
      }
      return app(
        AlignedTooltip(
          controller: controller,
          animatedTransitionBuilder: transition,
          tailBuilder: tailBuilder,
          curve: Curves.linear,
          reverseCurve: Curves.linear,
          fadeInDuration: const Duration(milliseconds: 100),
          fadeOutDuration: const Duration(milliseconds: 100),
          hoverShowDuration: Duration.zero,
          content: content(),
          child: target(),
        ),
      );
    }

    Widget scale(
      BuildContext context,
      Animation<double> animation,
      Widget? child,
    ) {
      return ScaleTransition(scale: animation, child: child);
    }

    testWidgets('animates the bubble around its own center', (tester) async {
      await tester.pumpWidget(build(scale));
      controller.showTooltip();
      await tester.pump(Duration.zero);
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        tester.getRect(contentFinder),
        rectMoreOrLessEquals(const Rect.fromLTWH(375, 346, 50, 20)),
      );
      expect(
        find.ancestor(of: contentFinder, matching: find.byType(FadeTransition)),
        findsNothing,
        reason: 'it replaces the fade',
      );

      await tester.pump(const Duration(milliseconds: 51));
      expect(
        tester.getRect(contentFinder),
        const Rect.fromLTWH(350, 336, 100, 40),
      );

      // Runs backwards when the tooltip is hidden.
      controller.hideTooltip();
      await tester.pump(Duration.zero);
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        tester.getRect(contentFinder),
        rectMoreOrLessEquals(const Rect.fromLTWH(375, 346, 50, 20)),
      );
      await tester.pump(const Duration(milliseconds: 51));
      await tester.pump();
      expect(contentFinder, findsNothing);
    });

    testWidgets('works in an area', (tester) async {
      await tester.pumpWidget(build(scale, area: true));
      controller.showTooltip();
      await tester.pump(Duration.zero);
      await tester.pump(const Duration(milliseconds: 75));
      expect(
        tester.getRect(contentFinder),
        rectMoreOrLessEquals(const Rect.fromLTWH(375, 346, 50, 20)),
      );
    });

    testWidgets('moves the tail together with the bubble', (tester) async {
      await tester.pumpWidget(
        build(
          (context, animation, child) => SlideTransition(
            position: animation.drive(
              Tween(begin: const Offset(0, 1), end: Offset.zero),
            ),
            child: child,
          ),
        ),
      );
      controller.showTooltip();
      await tester.pump(Duration.zero);
      await tester.pump(const Duration(milliseconds: 50));

      // Half of the height of the bubble below its final position.
      expect(
        tester.getRect(contentFinder),
        rectMoreOrLessEquals(const Rect.fromLTWH(350, 356, 100, 40)),
      );
      expect(
        tester.renderObject(find.byType(PositionedTooltip)),
        paints
          ..shadow()
          ..path(
            includes: const [Offset(355, 360), Offset(400, 350)],
            excludes: const [Offset(400, 338), Offset(380, 350)],
          ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('can be changed while the tooltip is open', (tester) async {
      await tester.pumpWidget(
        build(AlignedTooltipInterface.defaultAnimatedTransitionBuilder),
      );
      await show(tester);
      expect(find.byType(ScaleTransition), findsNothing);

      await tester.pumpWidget(build(scale));
      await tester.pump();
      expect(
        find.ancestor(
          of: contentFinder,
          matching: find.byType(ScaleTransition),
        ),
        findsOneWidget,
      );
      expect(
        tester.renderObject(find.byType(PositionedTooltip)),
        paints
          ..shadow()
          ..path(includes: const [Offset(400, 330)]),
        reason: 'the new bubble knows where the target is',
      );
    });

    testWidgets('can be combined with a custom tail', (tester) async {
      await tester.pumpWidget(
        build(
          scale,
          tailBuilder: AlignedTooltipInterface.defaultBezierTailBuilder,
        ),
      );
      await show(tester);
      expect(
        tester.renderObject(find.byType(PositionedTooltip)),
        paints
          ..shadow()
          ..path(
            includes: const [Offset(355, 340), Offset(400, 330)],
            // Inside the triangular tail, but next to the curved one.
            excludes: const [Offset(394, 329)],
          ),
      );
    });
  });

  testWidgets('changes are applied while the tooltip is open', (tester) async {
    Widget build({
      double offset = 0,
      double tailLength = 16,
      double tailBaseWidth = 32,
      double elevation = 4,
      BorderRadius borderRadius = BorderRadius.zero,
      Shadow? shadow,
      EdgeInsets margin = const EdgeInsets.all(8),
      AxisDirection direction = AxisDirection.down,
    }) {
      return app(
        AlignedTooltip(
          controller: controller,
          offset: offset,
          tailLength: tailLength,
          tailBaseWidth: tailBaseWidth,
          elevation: elevation,
          borderRadius: borderRadius,
          shadow: shadow,
          margin: margin,
          preferredDirection: direction,
          content: content(),
          child: target(),
        ),
      );
    }

    Future<Rect> update(Widget widget) async {
      await tester.pumpWidget(widget);
      await tester.pump();
      return tester.getRect(contentFinder);
    }

    await tester.pumpWidget(build());
    await show(tester);
    final bubble = tester.renderObject(find.byType(PositionedTooltip));

    expect(
      await update(build(offset: 10)),
      const Rect.fromLTWH(350, 346, 100, 40),
    );
    expect(
      await update(build(tailLength: 30)),
      const Rect.fromLTWH(350, 350, 100, 40),
    );
    expect(
      await update(build(margin: const EdgeInsets.only(left: 380))),
      const Rect.fromLTWH(380, 336, 100, 40),
    );
    expect(
      await update(build(direction: AxisDirection.up)),
      const Rect.fromLTWH(350, 224, 100, 40),
    );

    await update(build());
    const corner = Offset(351, 337);
    const besideTail = Offset(389, 334);
    expect(
      bubble,
      paints
        ..shadow(elevation: 4)
        ..path(includes: const [corner, besideTail]),
    );
    await update(build(borderRadius: BorderRadius.circular(10)));
    expect(
      bubble,
      paints
        ..shadow()
        ..path(excludes: const [corner]),
    );
    await update(build(tailBaseWidth: 10));
    expect(
      bubble,
      paints
        ..shadow()
        ..path(excludes: const [besideTail]),
    );
    await update(build(elevation: 9, shadow: const Shadow(color: Colors.red)));
    expect(bubble, paints..shadow(elevation: 9, color: Colors.red));
  });

  testWidgets('the render objects describe their geometry', (tester) async {
    await tester.pumpWidget(
      app(
        AlignedTooltip(
          controller: controller,
          content: content(),
          child: target(),
        ),
      ),
    );
    await show(tester);

    expect(
      tester.renderObject(find.byType(PositionedTooltip)).toStringDeep(),
      allOf(
        contains('axisDirection: down'),
        contains('target: Offset(400.0, 300.0)'),
        contains('targetSize: Size(40.0, 40.0)'),
      ),
    );
    expect(
      tester.renderObject(find.byType(TooltipBubble)).toStringDeep(),
      allOf(contains('direction: down'), contains('tailLength: 16.0')),
    );
  });

  group('PositionedTooltip in unbounded space', () {
    Widget build(Widget child) {
      return Directionality(
        textDirection: TextDirection.ltr,
        child: UnconstrainedBox(
          alignment: Alignment.topLeft,
          child: PositionedTooltip(
            placement: TooltipPlacement(),
            margin: EdgeInsets.zero,
            targetSize: const Size(10, 10),
            target: const Offset(5, 5),
            offset: 0,
            preferredDirection: AxisDirection.down,
            tailLength: 5,
            textDirection: TextDirection.ltr,
            scrollPosition: null,
            child: child,
          ),
        ),
      );
    }

    testWidgets('has the size of its child', (tester) async {
      await tester.pumpWidget(build(content()));
      final box = tester.renderObject<RenderBox>(
        find.byType(PositionedTooltip),
      );
      expect(box.size, kContentSize);
      expect(box.getDryLayout(const BoxConstraints()), kContentSize);
    });
  });
}
