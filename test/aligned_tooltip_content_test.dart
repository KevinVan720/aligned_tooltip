import 'package:aligned_tooltip/aligned_tooltip.dart';
import 'package:aligned_tooltip/src/tooltip_bubble.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_utils.dart';

/// Tests of the interaction with the content of the tooltip, and of what the
/// content inherits from the place the tooltip is used in.
void main() {
  late AlignedTooltipController controller;
  late int taps;
  late int dismissed;

  setUp(() {
    controller = AlignedTooltipController();
    taps = 0;
    dismissed = 0;
  });

  tearDown(() => controller.dispose());

  Widget button() {
    return TextButton(
      key: contentKey,
      onPressed: () => taps++,
      child: const Text('Learn more'),
    );
  }

  Future<void> show(WidgetTester tester) async {
    controller.showTooltip();
    await tester.pump(Duration.zero);
    await tester.pump(kFadeIn);
    expect(contentFinder, findsOneWidget);
  }

  /// Presses at [location] for as long as a finger typically does.
  Future<void> press(
    WidgetTester tester,
    Offset location, {
    Duration duration = const Duration(milliseconds: 80),
  }) async {
    final gesture = await tester.startGesture(location);
    await pumpFor(tester, duration);
    await gesture.up();
    await tester.pump();
  }

  Future<TestGesture> hover(WidgetTester tester, Offset location) async {
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(location);
    await tester.pump(Duration.zero);
    await tester.pump(kFadeIn);
    return gesture;
  }

  /// The widget to test in an [AlignedTooltip] and an [AlignedTooltipEntry].
  final builders = <String, Widget Function(Widget content)>{
    'AlignedTooltip': (content) => app(
          AlignedTooltip(
            controller: controller,
            onDismiss: () => dismissed++,
            content: content,
            child: target(),
          ),
        ),
    'AlignedTooltipEntry': (content) => MaterialApp(
          home: AlignedTooltipArea(
            builder: (context, tooltip, scrim) => Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: AlignedTooltipEntry(
                    controller: controller,
                    onDismiss: () => dismissed++,
                    content: content,
                    child: target(),
                  ),
                ),
                scrim,
                tooltip,
              ],
            ),
          ),
        ),
  };

  for (final MapEntry(key: name, value: build) in builders.entries) {
    group('content of a non-modal $name', () {
      testWidgets('a button can be pressed', (tester) async {
        await tester.pumpWidget(build(button()));
        await show(tester);
        await press(tester, tester.getCenter(contentFinder));
        expect(taps, 1);

        // Like any other tap, it closes the tooltip.
        await tester.pumpAndSettle(const Duration(milliseconds: 200));
        expect(contentFinder, findsNothing);
        expect(dismissed, 1);
      });

      testWidgets('a button can be pressed after a long press on the target', (
        tester,
      ) async {
        await tester.pumpWidget(build(button()));
        await tester.longPress(find.byKey(targetKey));
        await tester.pump(kFadeIn);
        // Pressed right before the tooltip would hide by itself (1.5s after
        // the end of the long press), and released after that.
        await tester.pump(const Duration(milliseconds: 1300));
        await press(
          tester,
          tester.getCenter(contentFinder),
          duration: const Duration(milliseconds: 300),
        );
        expect(taps, 1);
        await tester.pumpAndSettle(const Duration(milliseconds: 200));
        expect(contentFinder, findsNothing);
      });

      testWidgets('a press on plain content closes it on release', (
        tester,
      ) async {
        await tester.pumpWidget(build(content()));
        await show(tester);
        final gesture = await tester.startGesture(
          tester.getCenter(contentFinder),
        );
        await tester.pump(const Duration(seconds: 1));
        expect(contentFinder, findsOneWidget);
        await gesture.up();
        await tester.pumpAndSettle(const Duration(milliseconds: 200));
        expect(contentFinder, findsNothing);
        expect(dismissed, 1);
      });

      testWidgets(
          'a press closes it on release, also if a mouse was over it '
          'the last time', (tester) async {
        await tester.pumpWidget(build(content()));
        await show(tester);
        final mouse = await hover(tester, tester.getCenter(contentFinder));
        controller.hideTooltip(immediately: true);
        await tester.pump();
        await mouse.moveTo(Offset.zero);
        await tester.pump();
        await show(tester);
        await press(tester, tester.getCenter(contentFinder));
        await tester.pumpAndSettle(const Duration(milliseconds: 200));
        expect(contentFinder, findsNothing);
        expect(dismissed, 2);
      });

      testWidgets('it can be scrolled', (tester) async {
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        await tester.pumpWidget(
          build(
            SizedBox(
              key: contentKey,
              width: 100,
              height: 100,
              child: ListView(
                controller: scroll,
                children: const [SizedBox(height: 1000)],
              ),
            ),
          ),
        );
        await show(tester);
        final gesture = await tester.startGesture(
          tester.getCenter(contentFinder),
        );
        for (var i = 0; i < 5; i++) {
          await gesture.moveBy(const Offset(0, -20));
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(scroll.offset, greaterThan(0));
        await gesture.up();
        await tester.pumpAndSettle(const Duration(milliseconds: 200));
        expect(contentFinder, findsNothing);
      });

      testWidgets('a press outside still hides it immediately', (tester) async {
        await tester.pumpWidget(build(button()));
        await show(tester);
        final gesture = await tester.startGesture(const Offset(10, 10));
        await tester.pump();
        expect(contentFinder, findsNothing);
        expect(dismissed, 1);
        await gesture.up();
        await tester.pump();
      });

      testWidgets('it stays open while the mouse is over it', (tester) async {
        await tester.pumpWidget(build(button()));
        final gesture = await hover(
          tester,
          tester.getCenter(find.byKey(targetKey)),
        );
        expect(contentFinder, findsOneWidget);

        await gesture.moveTo(tester.getCenter(contentFinder));
        await pumpFor(tester, const Duration(seconds: 2));
        expect(contentFinder, findsOneWidget);
        expect(contentOpacity(tester), 1.0);

        // Clicking does not close it either.
        await gesture.down(tester.getCenter(contentFinder));
        await pumpFor(tester, const Duration(milliseconds: 80));
        await gesture.up();
        await pumpFor(tester, const Duration(seconds: 1));
        expect(taps, 1);
        expect(contentFinder, findsOneWidget);
        expect(dismissed, 0);

        await gesture.moveTo(const Offset(10, 10));
        await pumpFor(tester, const Duration(milliseconds: 300));
        expect(contentFinder, findsNothing);
        expect(dismissed, 1);
      });

      testWidgets('it stays open when the mouse crosses the gap slowly', (
        tester,
      ) async {
        await tester.pumpWidget(build(button()));
        final gesture = await hover(
          tester,
          tester.getCenter(find.byKey(targetKey)),
        );
        final targetRect = tester.getRect(find.byKey(targetKey));
        await gesture.moveTo(targetRect.bottomCenter + const Offset(0, 8));
        // The tooltip starts to fade out after 100ms.
        await pumpFor(tester, const Duration(milliseconds: 140));
        expect(contentOpacity(tester), inExclusiveRange(0, 1));

        await gesture.moveTo(tester.getCenter(contentFinder));
        await pumpFor(tester, const Duration(seconds: 1));
        expect(contentOpacity(tester), 1.0);
        expect(dismissed, 0);

        // Back to the target.
        await gesture.moveTo(targetRect.center);
        await pumpFor(tester, const Duration(seconds: 1));
        expect(contentOpacity(tester), 1.0);
        expect(dismissed, 0);
      });

      testWidgets('dragging the mouse out of it closes it on release', (
        tester,
      ) async {
        await tester.pumpWidget(build(button()));
        final gesture = await hover(
          tester,
          tester.getCenter(find.byKey(targetKey)),
        );
        await gesture.moveTo(tester.getCenter(contentFinder));
        await tester.pump();
        await gesture.down(tester.getCenter(contentFinder));
        await gesture.moveTo(const Offset(10, 10));
        await pumpFor(tester, const Duration(seconds: 1));
        expect(contentFinder, findsOneWidget);
        await gesture.up();
        await pumpFor(tester, const Duration(milliseconds: 300));
        expect(contentFinder, findsNothing);
      });
    });
  }

  testWidgets('with a manual trigger, moving the mouse over it has no effect', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        AlignedTooltip(
          controller: controller,
          triggerMode: TooltipTriggerMode.manual,
          content: content(),
          child: target(),
        ),
      ),
    );
    await show(tester);
    final gesture = await hover(tester, tester.getCenter(contentFinder));
    await gesture.moveTo(const Offset(10, 10));
    await pumpFor(tester, const Duration(seconds: 1));
    expect(contentFinder, findsOneWidget);
  });

  group('the content uses', () {
    late BuildContext contentContext;
    final contextContent = Builder(
      key: contentKey,
      builder: (context) {
        contentContext = context;
        return const SizedBox(width: 100, height: 40);
      },
    );

    Color bubbleColor(WidgetTester tester) => tester
        .widget<TooltipBubble>(find.byType(TooltipBubble))
        .backgroundColor;

    testWidgets('the theme of the target', (tester) async {
      final dark = ThemeData.dark();
      await tester.pumpWidget(
        app(
          theme: ThemeData.light(),
          Theme(
            data: dark,
            child: AlignedTooltip(
              controller: controller,
              content: contextContent,
              child: target(),
            ),
          ),
        ),
      );
      await show(tester);
      expect(Theme.of(contentContext).brightness, Brightness.dark);
      expect(
        DefaultTextStyle.of(contentContext).style.color,
        dark.textTheme.bodyMedium!.color,
      );
      expect(IconTheme.of(contentContext).color, dark.iconTheme.color);
      expect(bubbleColor(tester), dark.cardColor);
    });

    testWidgets('the theme of the target after it changed', (tester) async {
      // The same widget, so that only its theme changes.
      final tooltip = AlignedTooltip(
        controller: controller,
        content: contextContent,
        child: target(),
      );
      Widget build(ThemeData data) => app(Theme(data: data, child: tooltip));
      await tester.pumpWidget(build(ThemeData.light()));
      await show(tester);
      expect(Theme.of(contentContext).brightness, Brightness.light);

      await tester.pumpWidget(build(ThemeData.dark()));
      await tester.pump();
      expect(Theme.of(contentContext).brightness, Brightness.dark);
      expect(bubbleColor(tester), ThemeData.dark().cardColor);
    });

    testWidgets('the theme of the target in an area', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: AlignedTooltipArea(
            builder: (context, tooltip, scrim) => Stack(
              fit: StackFit.expand,
              children: [
                Theme(
                  data: ThemeData.dark(),
                  child: Center(
                    child: AlignedTooltipEntry(
                      controller: controller,
                      content: contextContent,
                      child: target(),
                    ),
                  ),
                ),
                scrim,
                tooltip,
              ],
            ),
          ),
        ),
      );
      await show(tester);
      expect(Theme.of(contentContext).brightness, Brightness.dark);
    });

    testWidgets('its own icon theme, not the one of the target', (
      tester,
    ) async {
      // The colors of an app bar or a button are not readable on the tooltip.
      await tester.pumpWidget(
        app(
          theme: ThemeData.light(),
          IconTheme(
            data: const IconThemeData(color: Color(0xFFFFFFFF)),
            child: AlignedTooltip(
              controller: controller,
              content: contextContent,
              child: target(),
            ),
          ),
        ),
      );
      await show(tester);
      expect(
        IconTheme.of(contentContext).color,
        ThemeData.light().iconTheme.color,
      );
    });

    testWidgets('the ambient text direction by default', (tester) async {
      Widget build(TextDirection ambient, {TextDirection? textDirection}) {
        return app(
          Directionality(
            textDirection: ambient,
            child: AlignedTooltip(
              controller: controller,
              textDirection: textDirection,
              content: contextContent,
              child: target(),
            ),
          ),
        );
      }

      await tester.pumpWidget(build(TextDirection.rtl));
      await show(tester);
      expect(Directionality.of(contentContext), TextDirection.rtl);
      expect(
        tester.widget<TooltipBubble>(find.byType(TooltipBubble)).textDirection,
        TextDirection.rtl,
      );

      await tester.pumpWidget(build(TextDirection.ltr));
      await tester.pump();
      expect(Directionality.of(contentContext), TextDirection.ltr);

      await tester.pumpWidget(
        build(TextDirection.ltr, textDirection: TextDirection.rtl),
      );
      await tester.pump();
      expect(Directionality.of(contentContext), TextDirection.rtl);
    });
  });
}
