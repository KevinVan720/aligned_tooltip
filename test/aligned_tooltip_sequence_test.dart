import 'dart:math';
import 'dart:ui' show PointerDeviceKind;

import 'package:aligned_tooltip/aligned_tooltip.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_utils.dart';

/// Tests of tooltips that are shown and hidden again before the previous change
/// is finished: whatever was asked for last has to win.
void main() {
  const kWait = Duration(milliseconds: 300);

  late AlignedTooltipController controller;

  /// The calls of `onShow` and `onDismiss`.
  late List<String> events;

  setUp(() {
    controller = AlignedTooltipController();
    events = [];
  });

  tearDown(() => controller.dispose());

  /// An app with a tooltip, or with an entry of an [AlignedTooltipArea].
  Widget build({
    bool isEntry = false,
    bool isModal = false,
    Duration? waitDuration,
    VoidCallback? onShow,
    VoidCallback? onDismiss,
  }) {
    void handleShow() {
      events.add('show');
      onShow?.call();
    }

    void handleDismiss() {
      events.add('dismiss');
      onDismiss?.call();
    }

    if (!isEntry) {
      return app(
        AlignedTooltip(
          controller: controller,
          isModal: isModal,
          waitDuration: waitDuration,
          onShow: handleShow,
          onDismiss: handleDismiss,
          content: content(),
          child: target(),
        ),
      );
    }
    return MaterialApp(
      home: AlignedTooltipArea(
        builder: (context, tooltip, scrim) => Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: AlignedTooltipEntry(
                controller: controller,
                isModal: isModal,
                waitDuration: waitDuration,
                onShow: handleShow,
                onDismiss: handleDismiss,
                content: content(),
                child: target(),
              ),
            ),
            scrim,
            tooltip,
          ],
        ),
      ),
    );
  }

  /// Runs all the animations and timers.
  Future<void> settle(WidgetTester tester) =>
      pumpFor(tester, const Duration(seconds: 2));

  Future<TestGesture> addMouse(WidgetTester tester) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    return mouse;
  }

  group('any sequence of requests', () {
    for (final (isEntry, isModal, waitDuration) in const [
      (false, false, Duration.zero),
      (false, false, kWait),
      (false, true, Duration.zero),
      (false, true, kWait),
      (true, false, Duration.zero),
      (true, false, kWait),
      (true, true, Duration.zero),
      (true, true, kWait),
    ]) {
      testWidgets(
        '(${isEntry ? 'AlignedTooltipEntry' : 'AlignedTooltip'}, '
        'isModal: $isModal, waitDuration: ${waitDuration.inMilliseconds} ms)',
        (tester) async {
          final mouse = await addMouse(tester);
          await tester.pumpWidget(
            build(
              isEntry: isEntry,
              isModal: isModal,
              waitDuration: waitDuration,
            ),
          );
          for (var seed = 0; seed < 25; seed++) {
            final random = Random(seed);
            final steps = <String>[];
            final waiting = <String>{};
            var isHovered = false;
            var shouldBeVisible = false;

            void waitFor(Future<void> future) {
              final step = '${steps.length}: ${steps.last}';
              waiting.add(step);
              future.whenComplete(() => waiting.remove(step));
            }

            for (var i = 2 + random.nextInt(4); i > 0; i--) {
              final immediately = random.nextBool();
              final suffix = immediately ? ' immediately' : '';
              switch (random.nextInt(isModal ? 2 : 3)) {
                case 0:
                  steps.add('show$suffix');
                  waitFor(controller.showTooltip(immediately: immediately));
                  shouldBeVisible = true;
                case 1:
                  steps.add('hide$suffix');
                  waitFor(controller.hideTooltip(immediately: immediately));
                  shouldBeVisible = false;
                case 2:
                  isHovered = !isHovered;
                  steps.add(isHovered ? 'enter' : 'leave');
                  await mouse.moveTo(
                    isHovered ? const Offset(400, 300) : Offset.zero,
                  );
                  shouldBeVisible = isHovered;
              }
              // Within one frame, while it waits, while it fades or afterwards.
              final pause = const [
                0,
                0,
                20,
                60,
                120,
                160,
                400,
              ][random.nextInt(7)];
              steps.add('$pause ms');
              await pumpFor(
                tester,
                Duration(milliseconds: pause),
                step: const Duration(milliseconds: 10),
              );
            }
            await settle(tester);

            final reason = 'seed $seed: ${steps.join(', ')}';
            expect(
              contentFinder,
              shouldBeVisible ? findsOneWidget : findsNothing,
              reason: reason,
            );
            expect(
              controller.value,
              shouldBeVisible
                  ? TooltipStatus.isShowing
                  : TooltipStatus.isHidden,
              reason: reason,
            );
            expect(waiting, isEmpty, reason: reason);
            // It is only shown again after it was dismissed.
            expect(
              events.join(' '),
              isNot(contains('show show')),
              reason: reason,
            );
            expect(
              events.lastOrNull == 'show',
              shouldBeVisible,
              reason: '$reason $events',
            );

            await mouse.moveTo(Offset.zero);
            controller.hideTooltip(immediately: true);
            await settle(tester);
            events.clear();
          }
        },
      );
    }
  });

  testWidgets('hiding it in the frame in which it is shown', (tester) async {
    await tester.pumpWidget(build());
    controller
      ..showTooltip(immediately: true)
      ..hideTooltip(immediately: true);
    await settle(tester);
    expect(contentFinder, findsNothing);
    expect(events, isEmpty);
  });

  testWidgets('coming back with the mouse while it fades out', (tester) async {
    await tester.pumpWidget(build(waitDuration: kWait));
    final mouse = await addMouse(tester);
    await mouse.moveTo(const Offset(400, 300));
    await settle(tester);
    expect(contentFinder, findsOneWidget);

    await mouse.moveTo(Offset.zero);
    await pumpFor(tester, const Duration(milliseconds: 140));
    expect(contentOpacity(tester), inExclusiveRange(0, 1));
    await mouse.moveTo(const Offset(400, 300));
    await settle(tester);
    expect(contentFinder, findsOneWidget);
    expect(events, ['show', 'dismiss', 'show']);
  });

  for (final isImmediate in [false, true]) {
    testWidgets(
      'a press that is dismissed (immediately: $isImmediate) does not '
      'delay how a hovered tooltip closes later on',
      (tester) async {
        await tester.pumpWidget(build());
        final press = await tester.startGesture(const Offset(400, 300));
        await pumpFor(tester, const Duration(seconds: 1));
        expect(contentFinder, findsOneWidget);
        if (isImmediate) {
          controller.hideTooltip(immediately: true);
        } else {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        }
        await settle(tester);
        expect(contentFinder, findsNothing);
        await press.up();

        final mouse = await addMouse(tester);
        await mouse.moveTo(const Offset(400, 300));
        await settle(tester);
        expect(contentFinder, findsOneWidget);
        await mouse.moveTo(Offset.zero);
        // 100 ms until it fades out, instead of 1.5 seconds.
        await pumpFor(tester, const Duration(milliseconds: 300));
        expect(contentFinder, findsNothing);
      },
    );
  }

  testWidgets('the escape key wins against a mouse that came back before', (
    tester,
  ) async {
    await tester.pumpWidget(build(waitDuration: kWait));
    final mouse = await addMouse(tester);
    await mouse.moveTo(const Offset(400, 300));
    await settle(tester);
    await mouse.moveTo(tester.getCenter(contentFinder));
    await tester.pump();
    // This would show the tooltip after a while.
    await mouse.moveTo(const Offset(400, 300));
    await tester.pump();
    expect(contentFinder, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    expect(contentFinder, findsNothing);
    expect(events, ['show', 'dismiss']);
  });

  group('the futures of the controller', () {
    testWidgets('complete if the tooltip is removed', (tester) async {
      for (final request in [controller.showTooltip, controller.hideTooltip]) {
        var completed = 0;
        await tester.pumpWidget(build(waitDuration: kWait));
        controller.showTooltip(immediately: true);
        await settle(tester);
        request().whenComplete(() => completed++);
        await tester.pumpWidget(app(target()));
        await tester.pump();
        expect(completed, 1);
      }
    });

    testWidgets('complete if the fade in is interrupted', (tester) async {
      await tester.pumpWidget(build());
      var completed = 0;
      controller.showTooltip().whenComplete(() => completed++);
      await pumpFor(tester, const Duration(milliseconds: 100));
      expect(contentOpacity(tester), inExclusiveRange(0, 1));
      expect(completed, 0);
      await tester.tapAt(const Offset(10, 10));
      await tester.pump();
      expect(completed, 1);
      expect(controller.value, TooltipStatus.isHidden);
      // It was never fully visible.
      expect(events, ['dismiss']);
    });

    testWidgets('complete right away if there is nothing to do', (
      tester,
    ) async {
      await tester.pumpWidget(build());
      var hidden = 0;
      for (final immediately in [false, true]) {
        controller
            .hideTooltip(immediately: immediately)
            .whenComplete(() => hidden++);
      }
      await tester.pump();
      expect(hidden, 2);
      controller.showTooltip();
      await settle(tester);
      var completed = false;
      controller.showTooltip().whenComplete(() => completed = true);
      await tester.pump(Duration.zero);
      expect(completed, isTrue);
      expect(events, ['show']);
    });

    testWidgets('complete if the mouse keeps the tooltip open', (tester) async {
      await tester.pumpWidget(build());
      controller.showTooltip();
      await settle(tester);
      var completed = false;
      controller.hideTooltip().whenComplete(() => completed = true);
      final mouse = await addMouse(tester);
      await mouse.moveTo(tester.getCenter(contentFinder));
      await tester.pump();
      expect(completed, isTrue);
      await settle(tester);
      expect(contentFinder, findsOneWidget);
    });

    testWidgets('complete once the tooltip is hidden', (tester) async {
      await tester.pumpWidget(build());
      controller.showTooltip();
      await settle(tester);
      final completed = <String>[];
      controller.hideTooltip().whenComplete(() => completed.add('hide'));
      await pumpFor(tester, const Duration(milliseconds: 150));
      expect(completed, isEmpty);
      controller
          .hideTooltip(immediately: true)
          .whenComplete(() => completed.add('hide now'));
      expect(contentFinder, findsOneWidget);
      await tester.pump();
      expect(contentFinder, findsNothing);
      expect(completed, ['hide', 'hide now']);
    });
  });

  group('a callback can', () {
    testWidgets('hide the tooltip in onShow', (tester) async {
      await tester.pumpWidget(
        build(onShow: () => controller.hideTooltip(immediately: true)),
      );
      controller.showTooltip();
      await settle(tester);
      expect(contentFinder, findsNothing);
      expect(controller.value, TooltipStatus.isHidden);
      expect(events, ['show', 'dismiss']);
    });

    testWidgets('hide the tooltip in onDismiss', (tester) async {
      await tester.pumpWidget(
        build(onDismiss: () => controller.hideTooltip(immediately: true)),
      );
      controller.showTooltip();
      await settle(tester);
      controller.hideTooltip();
      await settle(tester);
      expect(contentFinder, findsNothing);
      expect(events, ['show', 'dismiss']);
    });

    testWidgets('show the tooltip again in onDismiss', (tester) async {
      await tester.pumpWidget(build(onDismiss: controller.showTooltip));
      controller.showTooltip();
      await settle(tester);
      controller.hideTooltip(immediately: true);
      await settle(tester);
      expect(contentFinder, findsOneWidget);
      expect(controller.value, TooltipStatus.isShowing);
      expect(events, ['show', 'dismiss', 'show']);
    });
  });

  testWidgets('a tooltip without a fade is shown and hidden', (tester) async {
    await tester.pumpWidget(
      app(
        AlignedTooltip(
          controller: controller,
          fadeInDuration: Duration.zero,
          fadeOutDuration: Duration.zero,
          onShow: () => events.add('show'),
          onDismiss: () => events.add('dismiss'),
          content: content(),
          child: target(),
        ),
      ),
    );
    var completed = 0;
    controller.showTooltip().whenComplete(() => completed++);
    await tester.pump(Duration.zero);
    await tester.pump();
    expect(contentOpacity(tester), 1);
    expect(events, ['show']);
    expect(completed, 1);
    controller.hideTooltip().whenComplete(() => completed++);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(contentFinder, findsNothing);
    expect(events, ['show', 'dismiss']);
    expect(completed, 2);
  });

  group('while its tickers are muted, the tooltip', () {
    Future<void> pump(WidgetTester tester, {required bool isMuted}) =>
        tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: TickerMode(
                enabled: !isMuted,
                child: AlignedTooltip(
                  controller: controller,
                  onShow: () => events.add('show'),
                  onDismiss: () => events.add('dismiss'),
                  content: content(),
                  child: target(),
                ),
              ),
            ),
          ),
        );

    testWidgets('is hidden by the escape key', (tester) async {
      await pump(tester, isMuted: false);
      controller.showTooltip();
      await settle(tester);
      await pump(tester, isMuted: true);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(contentFinder, findsNothing);
      expect(events, ['show', 'dismiss']);
    });

    testWidgets('is hidden after its time', (tester) async {
      await pump(tester, isMuted: false);
      await tester.longPress(find.byKey(targetKey));
      await tester.pump(kFadeIn);
      await pump(tester, isMuted: true);
      await settle(tester);
      expect(contentFinder, findsNothing);
      expect(events, ['show', 'dismiss']);
    });

    testWidgets('fades in and out completely', (tester) async {
      await pump(tester, isMuted: false);
      var completed = 0;
      controller.showTooltip().whenComplete(() => completed++);
      await pumpFor(tester, const Duration(milliseconds: 100));
      expect(contentOpacity(tester), inExclusiveRange(0, 1));
      await pump(tester, isMuted: true);
      await pumpFor(tester, const Duration(milliseconds: 100));
      expect(contentOpacity(tester), 1);
      expect(events, ['show']);
      expect(completed, 1);

      await pump(tester, isMuted: false);
      controller.hideTooltip().whenComplete(() => completed++);
      await pumpFor(tester, const Duration(milliseconds: 140));
      expect(contentOpacity(tester), inExclusiveRange(0, 1));
      await pump(tester, isMuted: true);
      await pumpFor(tester, const Duration(milliseconds: 100));
      expect(contentFinder, findsNothing);
      expect(events, ['show', 'dismiss']);
      expect(completed, 2);
    });
  });
}
