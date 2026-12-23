import 'package:aligned_tooltip/aligned_tooltip.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_utils.dart';

/// Tests of tooltips whose page is covered, replaced or popped while they are
/// visible.
void main() {
  late GlobalKey<NavigatorState> navigatorKey;
  late AlignedTooltipController controller;
  late int dismissed;
  late int shown;
  late int taps;

  setUp(() {
    navigatorKey = GlobalKey<NavigatorState>();
    controller = AlignedTooltipController();
    dismissed = 0;
    shown = 0;
    taps = 0;
  });

  tearDown(() => controller.dispose());

  Widget tooltip({bool isModal = true, Widget? tooltipContent}) {
    return AlignedTooltip(
      controller: controller,
      isModal: isModal,
      onShow: () => shown++,
      onDismiss: () => dismissed++,
      content: tooltipContent ?? content(),
      child: target(),
    );
  }

  Future<void> pumpHome(WidgetTester tester, Widget child) {
    return tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        home: Center(child: child),
      ),
    );
  }

  Future<void> show(WidgetTester tester) async {
    controller.showTooltip();
    await tester.pump(Duration.zero);
    await tester.pump(kFadeIn);
    expect(contentFinder, findsOneWidget);
  }

  Widget nextPage() {
    return Scaffold(
      body: Center(
        child: TextButton(onPressed: () => taps++, child: const Text('next')),
      ),
    );
  }

  Route<void> nextRoute() =>
      MaterialPageRoute<void>(builder: (_) => nextPage());

  /// Taps the button of [nextPage] a few times, like a user would.
  Future<void> tapNext(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('next'), warnIfMissed: false);
      await tester.pump(const Duration(seconds: 1));
    }
  }

  testWidgets('a page pushed over a modal tooltip can be used', (tester) async {
    await pumpHome(tester, tooltip());
    await show(tester);

    navigatorKey.currentState!.push(nextRoute());
    await tester.pumpAndSettle();
    await tapNext(tester);

    expect(taps, 3);
    expect(dismissed, 1);
    expect(controller.value, TooltipStatus.isHidden);
  });

  testWidgets('the content of a modal tooltip can push a page', (tester) async {
    await pumpHome(
      tester,
      tooltip(
        tooltipContent: TextButton(
          key: contentKey,
          onPressed: () => navigatorKey.currentState!.push(nextRoute()),
          child: const Text('open'),
        ),
      ),
    );
    await show(tester);

    await tester.tap(contentFinder);
    await tester.pumpAndSettle();
    await tapNext(tester);

    expect(taps, 3);
    expect(dismissed, 1);
  });

  testWidgets('a dialog opened over a modal tooltip can be used', (
    tester,
  ) async {
    await pumpHome(tester, tooltip());
    await show(tester);

    showDialog<void>(
      context: navigatorKey.currentContext!,
      builder: (_) => AlertDialog(
        content: TextButton(onPressed: () => taps++, child: const Text('next')),
      ),
    );
    await tester.pumpAndSettle();
    await tapNext(tester);

    expect(taps, 3);
    expect(dismissed, 1);
  });

  testWidgets('a modal tooltip shown as a page is pushed does not cover it', (
    tester,
  ) async {
    await pumpHome(tester, tooltip());

    controller.showTooltip(immediately: true);
    navigatorKey.currentState!.push(nextRoute());
    await tester.pumpAndSettle();
    await tapNext(tester);

    expect(taps, 3);
    expect(shown, 0);
    expect(controller.value, TooltipStatus.isHidden);
  });

  testWidgets('a modal tooltip is not shown over another page', (tester) async {
    await pumpHome(tester, tooltip());
    navigatorKey.currentState!.push(nextRoute());
    await tester.pumpAndSettle();

    controller.showTooltip();
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    await tapNext(tester);

    expect(taps, 3);
    expect(shown, 0);
    expect(controller.value, TooltipStatus.isHidden);
  });

  testWidgets('a modal tooltip can be shown right after a page is popped', (
    tester,
  ) async {
    await pumpHome(tester, tooltip());
    final popped = navigatorKey.currentState!.push(nextRoute());
    await tester.pumpAndSettle();

    popped.then((_) => controller.showTooltip());
    navigatorKey.currentState!.pop();
    // The timer that shows the tooltip fires before the next frame.
    await tester.idle();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));

    expect(contentFinder, findsOneWidget);
    expect(shown, 1);
    expect(dismissed, 0);
    expect(controller.value, TooltipStatus.isShowing);
  });

  testWidgets('a modal tooltip can be shown again after coming back', (
    tester,
  ) async {
    await pumpHome(tester, tooltip());
    await show(tester);
    navigatorKey.currentState!.push(nextRoute());
    await tester.pumpAndSettle();
    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(contentFinder, findsNothing);

    await show(tester);
    expect(shown, 2);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    expect(contentFinder, findsNothing);
    expect(dismissed, 2);
  });

  for (final isModal in [true, false]) {
    final kind = isModal ? 'modal' : 'non-modal';

    testWidgets('the page of a visible $kind tooltip is replaced', (
      tester,
    ) async {
      await pumpHome(tester, tooltip(isModal: isModal));
      await show(tester);

      navigatorKey.currentState!.pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: Duration.zero,
          pageBuilder: (_, _, _) => nextPage(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(contentFinder, findsNothing);
      await tapNext(tester);
      expect(taps, 3);
      expect(dismissed, 1);
    });

    testWidgets('the page of a visible $kind tooltip is popped', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(navigatorKey: navigatorKey, home: nextPage()),
      );
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => Center(child: tooltip(isModal: isModal)),
        ),
      );
      await tester.pumpAndSettle();
      await show(tester);

      navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(contentFinder, findsNothing);
      await tapNext(tester);
      expect(taps, 3);
      expect(dismissed, 1);
    });
  }

  testWidgets('nobody waits for a modal tooltip on a covered page', (
    tester,
  ) async {
    await pumpHome(tester, tooltip());
    navigatorKey.currentState!.push(nextRoute());
    await tester.pumpAndSettle();
    var completed = false;
    controller.showTooltip().whenComplete(() => completed = true);
    await tester.pump(Duration.zero);
    await tester.pump(kFadeIn);
    expect(completed, isTrue);
    expect(controller.value, TooltipStatus.isHidden);

    // It does not appear later on either.
    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(contentFinder, findsNothing);
    expect(shown, 0);
  });

  testWidgets('a modal tooltip does not need a Navigator', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Overlay.wrap(child: Center(child: tooltip())),
      ),
    );
    await show(tester);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(contentFinder, findsNothing);
    expect(dismissed, 1);
  });

  testWidgets('a tooltip does not stop to fade out when it is covered', (
    tester,
  ) async {
    await pumpHome(
      tester,
      AlignedTooltip(
        controller: controller,
        // The transition of the page ends in the middle of this.
        fadeOutDuration: const Duration(seconds: 1),
        onDismiss: () => dismissed++,
        content: content(),
        child: target(),
      ),
    );
    await show(tester);
    controller.hideTooltip();
    navigatorKey.currentState!.push(nextRoute());
    await pumpFor(tester, const Duration(seconds: 2));
    expect(find.text('next'), findsOneWidget);
    expect(find.byKey(contentKey, skipOffstage: false), findsNothing);
    expect(dismissed, 1);
    expect(controller.value, TooltipStatus.isHidden);
  });

  testWidgets('a tooltip closes in time when a page is pushed', (tester) async {
    await pumpHome(tester, tooltip(isModal: false));
    await tester.longPress(find.byKey(targetKey));
    await tester.pump(kFadeIn);
    expect(contentFinder, findsOneWidget);
    navigatorKey.currentState!.push(nextRoute());
    await pumpFor(tester, const Duration(seconds: 1));
    expect(contentFinder, findsOneWidget);
    await pumpFor(tester, const Duration(seconds: 1));
    expect(contentFinder, findsNothing);
    expect(dismissed, 1);
  });

  testWidgets('a non-modal tooltip stays open under a pushed page', (
    tester,
  ) async {
    await pumpHome(tester, tooltip(isModal: false));
    await show(tester);
    navigatorKey.currentState!.push(nextRoute());
    await tester.pumpAndSettle();
    expect(dismissed, 0);
    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(contentFinder, findsOneWidget);
  });

  testWidgets('a modal tooltip can be dismissed while its tickers are muted', (
    tester,
  ) async {
    final tickersEnabled = ValueNotifier(true);
    addTearDown(tickersEnabled.dispose);
    final child = tooltip();
    await pumpHome(
      tester,
      ValueListenableBuilder(
        valueListenable: tickersEnabled,
        builder: (_, enabled, _) => TickerMode(enabled: enabled, child: child),
      ),
    );
    await show(tester);

    tickersEnabled.value = false;
    await tester.pump();
    await tester.tapAt(const Offset(10, 10));
    await pumpFor(tester, const Duration(seconds: 1));
    expect(contentFinder, findsNothing);
    expect(dismissed, 1);
  });
}
