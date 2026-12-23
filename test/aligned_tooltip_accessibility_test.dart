import 'dart:ui' show PointerDeviceKind;

import 'package:aligned_tooltip/aligned_tooltip.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'test_utils.dart';

/// Tests of tooltips that are used with a screen reader, a keyboard or the
/// system back button.
void main() {
  late GlobalKey<NavigatorState> navigatorKey;
  late AlignedTooltipController controller;
  late int shown;
  late int dismissed;

  setUp(() {
    navigatorKey = GlobalKey<NavigatorState>();
    controller = AlignedTooltipController();
    shown = 0;
    dismissed = 0;
  });

  tearDown(() => controller.dispose());

  Widget tooltip({
    bool isModal = false,
    bool barrierDismissible = true,
    TooltipTriggerMode? triggerMode,
    Widget tooltipContent = const Text('Content', key: contentKey),
    Widget child = const Text('Target'),
  }) {
    return AlignedTooltip(
      controller: controller,
      isModal: isModal,
      barrierDismissible: barrierDismissible,
      triggerMode: triggerMode,
      onShow: () => shown++,
      onDismiss: () => dismissed++,
      content: tooltipContent,
      child: child,
    );
  }

  /// Pumps an app with a first page, and [child] on a second page.
  Future<void> pumpSecondPage(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        home: const Scaffold(body: Text('First page')),
      ),
    );
    navigatorKey.currentState!
        .push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(body: Center(child: child)),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    expect(find.text('First page'), findsNothing);
  }

  Future<void> show(WidgetTester tester) async {
    controller.showTooltip();
    await tester.pump(Duration.zero);
    await tester.pump(kFadeIn);
    expect(contentFinder, findsOneWidget);
  }

  Future<void> pressBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  /// Finds what a screen reader can move to: nodes that are merged into another
  /// one, like the one of a button in a target, are skipped.
  FinderBase<SemanticsNode> nodeWith(String label) =>
      find.semantics.byPredicate(
        (node) =>
            !node.isMergedIntoParent && node.getSemanticsData().label == label,
        describeMatch: (_) => 'node labeled "$label"',
      );

  SemanticsData dataOf(String label) =>
      nodeWith(label).evaluate().single.getSemanticsData();

  /// The labels of everything a screen reader moves to, with its actions.
  List<String> stops(WidgetTester tester) => [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          '${node.getSemanticsData().label.replaceAll('\n', ' ')}: ${[
            for (final action in [
              SemanticsAction.tap,
              SemanticsAction.longPress,
            ])
              if (node.getSemanticsData().hasAction(action)) action.name,
          ].join(', ')}',
      ];

  group('screen readers', () {
    for (final (isModal, triggerMode, action)
        in const <(bool, TooltipTriggerMode?, SemanticsAction?)>[
      (false, null, SemanticsAction.longPress),
      (false, TooltipTriggerMode.longPress, SemanticsAction.longPress),
      (false, TooltipTriggerMode.tap, SemanticsAction.tap),
      (false, TooltipTriggerMode.manual, null),
      (true, null, SemanticsAction.tap),
      (true, TooltipTriggerMode.manual, null),
    ]) {
      testWidgets(
          'the target has the action ${action?.name} '
          '(isModal: $isModal, triggerMode: ${triggerMode?.name})', (
        tester,
      ) async {
        await tester.pumpWidget(
          app(tooltip(isModal: isModal, triggerMode: triggerMode)),
        );
        final data = dataOf('Target');
        for (final candidate in [
          SemanticsAction.tap,
          SemanticsAction.longPress,
        ]) {
          expect(data.hasAction(candidate), candidate == action);
        }
      });
    }

    testWidgets('get another action if the tooltip changes', (tester) async {
      for (final triggerMode in [
        TooltipTriggerMode.longPress,
        TooltipTriggerMode.tap,
        TooltipTriggerMode.longPress,
      ]) {
        await tester.pumpWidget(app(tooltip(triggerMode: triggerMode)));
        final data = dataOf('Target');
        final opensOnTap = triggerMode == TooltipTriggerMode.tap;
        expect(data.hasAction(SemanticsAction.tap), opensOnTap);
        expect(data.hasAction(SemanticsAction.longPress), !opensOnTap);
      }
    });

    testWidgets(
      'get another name of the action on iOS',
      (tester) async {
        for (final label in ['More', 'Details']) {
          await tester.pumpWidget(
            app(
              AlignedTooltip(
                semanticsActionLabel: label,
                content: content(),
                child: const Text('Target'),
              ),
            ),
          );
          final id = CustomSemanticsAction.getIdentifier(
            CustomSemanticsAction(label: label),
          );
          expect(dataOf('Target').customSemanticsActionIds, [id]);
        }
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets('open a tooltip that stays open, and close it again', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(tooltip(triggerMode: TooltipTriggerMode.tap)),
      );
      final node = nodeWith('Target');

      tester.semantics.tap(node);
      await tester.pumpAndSettle();
      expect(shown, 1);
      expect(controller.value, TooltipStatus.isShowing);
      expect(dataOf('Content').hasFlag(SemanticsFlag.isLiveRegion), isTrue);

      // There is no timer that closes it while it is being read.
      await tester.pump(const Duration(minutes: 1));
      expect(contentFinder, findsOneWidget);

      tester.semantics.tap(node);
      await tester.pumpAndSettle();
      expect(contentFinder, findsNothing);
      expect(dismissed, 1);

      // Afterwards, a long press or tap closes after a delay as usual.
      await tester.tap(find.text('Target'));
      await tester.pump(kFadeIn);
      expect(contentFinder, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpAndSettle();
      expect(contentFinder, findsNothing);
    });

    // To long press, TalkBack and VoiceOver pass the touch on to the app. There
    // is no semantics action in that case.
    for (final (name, triggerMode, child) in <(
      String,
      TooltipTriggerMode,
      Widget,
    )>[
      ('a text', TooltipTriggerMode.longPress, const Text('Target')),
      ('a text with a tap', TooltipTriggerMode.tap, const Text('Target')),
      (
        'a button',
        TooltipTriggerMode.longPress,
        TextButton(onPressed: () {}, child: const Text('Target')),
      ),
    ]) {
      testWidgets('keep a tooltip open that is opened by touching $name', (
        tester,
      ) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(accessibleNavigation: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await tester.pumpWidget(
          app(tooltip(triggerMode: triggerMode, child: child)),
        );
        Future<void> press() async {
          await (triggerMode == TooltipTriggerMode.tap
              ? tester.tap(find.text('Target'))
              : tester.longPress(find.text('Target')));
          await tester.pumpAndSettle();
        }

        await press();
        expect(shown, 1);
        await tester.pump(const Duration(minutes: 1));
        expect(contentFinder, findsOneWidget);

        // Using the content does not close it either.
        await tester.tap(contentFinder);
        await tester.pump(const Duration(minutes: 1));
        expect(contentFinder, findsOneWidget);

        // The same press closes it, instead of opening it again.
        await press();
        expect(contentFinder, findsNothing);
        expect((shown, dismissed), (1, 1));

        await press();
        expect(contentFinder, findsOneWidget);
        expect((shown, dismissed), (2, 1));

        // The semantics action works after a press as well.
        tester.semantics.performAction(
          nodeWith('Target'),
          triggerMode == TooltipTriggerMode.tap
              ? SemanticsAction.tap
              : SemanticsAction.longPress,
        );
        await tester.pumpAndSettle();
        expect(contentFinder, findsNothing);
        expect((shown, dismissed), (2, 2));
      });
    }

    testWidgets('close a tooltip opened by touch with the back button', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpSecondPage(tester, tooltip());
      await tester.longPress(find.text('Target'));
      await tester.pumpAndSettle();
      expect(contentFinder, findsOneWidget);

      await pressBack(tester);
      expect(contentFinder, findsNothing);
      expect(find.text('Target'), findsOneWidget);
    });

    testWidgets('can still use a button that is the target', (tester) async {
      var pressed = 0;
      await tester.pumpWidget(
        app(
          tooltip(
            child: TextButton(
              onPressed: () => pressed++,
              child: const Text('Target'),
            ),
          ),
        ),
      );
      // Both actions are on the node of the button.
      final node = nodeWith('Target');
      expect(dataOf('Target').hasAction(SemanticsAction.tap), isTrue);
      tester.semantics.tap(node);
      await tester.pumpAndSettle();
      expect(pressed, 1);
      expect(contentFinder, findsNothing);

      tester.semantics.longPress(node);
      await tester.pumpAndSettle();
      expect(pressed, 1);
      expect(contentFinder, findsOneWidget);
    });

    testWidgets('move once to a target with its own semantics', (tester) async {
      Widget button(String label) =>
          TextButton(onPressed: () {}, child: Text(label));
      for (final (triggerMode, child, expected)
          in <(TooltipTriggerMode, Widget, List<String>)>[
        // The tap of a button does not change.
        (TooltipTriggerMode.tap, button('A'), ['A: tap, longPress']),
        (TooltipTriggerMode.longPress, button('A'), ['A: tap, longPress']),
        (
          TooltipTriggerMode.tap,
          InkWell(onTap: () {}, child: const Text('A')),
          ['A: tap, longPress'],
        ),
        (
          TooltipTriggerMode.tap,
          const TextButton(onPressed: null, child: Text('A')),
          ['A: tap'],
        ),
        (
          TooltipTriggerMode.tap,
          Semantics(
            container: true,
            image: true,
            label: 'A',
            child: const SizedBox(width: 40, height: 40),
          ),
          ['A: tap'],
        ),
        // These can still be used separately.
        (
          TooltipTriggerMode.tap,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [button('A'), button('B')],
          ),
          ['A: tap', 'B: tap'],
        ),
        (
          TooltipTriggerMode.longPress,
          const SizedBox(
            width: 100,
            child: TextField(decoration: InputDecoration(labelText: 'A')),
          ),
          ['A: tap'],
        ),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: Material(
              child: Center(
                child: tooltip(triggerMode: triggerMode, child: child),
              ),
            ),
          ),
        );
        expect(stops(tester), expected, reason: '$triggerMode, $child');
      }
    });

    // TalkBack long presses the center of a node, which has to be the target.
    for (final (name, builder, title)
        in <(String, Widget Function(Widget target), String)>[
      (
        'a card',
        (target) => Card(child: Row(children: [const Text('Title'), target])),
        'Title: ',
      ),
      (
        'a list tile',
        (target) => ListTile(
              onTap: () {},
              title: const Text('Title'),
              trailing: target,
            ),
        'Title: tap',
      ),
    ]) {
      testWidgets('can long press a target in $name', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Material(
              child: Center(
                child: builder(
                  tooltip(
                    child: const Icon(Icons.info, semanticLabel: 'Info'),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(stops(tester), [title, 'Info: longPress']);
        expect(
          nodeWith('Info').evaluate().single.rect.size,
          tester.getSize(find.byType(Icon)),
        );
      });
    }

    testWidgets('can use the list tile of a target', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: ListTile(
              onTap: () => tapped++,
              title: const Text('Title'),
              trailing: tooltip(
                triggerMode: TooltipTriggerMode.tap,
                child: const Icon(Icons.info, semanticLabel: 'Info'),
              ),
            ),
          ),
        ),
      );
      expect(stops(tester), ['Title: tap', 'Info: tap']);
      tester.semantics.tap(nodeWith('Title'));
      await tester.pumpAndSettle();
      expect(tapped, 1);
      expect(contentFinder, findsNothing);
      tester.semantics.tap(nodeWith('Info'));
      await tester.pumpAndSettle();
      expect(tapped, 1);
      expect(contentFinder, findsOneWidget);
    });

    for (final (triggerMode, label) in const [
      (TooltipTriggerMode.tap, null),
      (TooltipTriggerMode.longPress, 'Afficher'),
    ]) {
      testWidgets(
        'have a named action for a button on iOS '
        '(triggerMode: ${triggerMode.name}, label: $label)',
        (tester) async {
          var pressed = 0;
          await tester.pumpWidget(
            app(
              AlignedTooltip(
                triggerMode: triggerMode,
                semanticsActionLabel: label,
                content: const Text('Content', key: contentKey),
                child: TextButton(
                  onPressed: () => pressed++,
                  child: const Text('Target'),
                ),
              ),
            ),
          );
          final action = CustomSemanticsAction(label: label ?? 'Show tooltip');
          final id = CustomSemanticsAction.getIdentifier(action);
          if (defaultTargetPlatform == TargetPlatform.iOS) {
            expect(dataOf('Target').customSemanticsActionIds, [id]);
            for (final finder in [findsOneWidget, findsNothing]) {
              tester.semantics.customAction(nodeWith('Target'), action);
              await tester.pumpAndSettle();
              expect(contentFinder, finder);
            }
            expect(pressed, 0);
          } else {
            expect(dataOf('Target').customSemanticsActionIds, isEmpty);
          }
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.iOS,
          TargetPlatform.android,
        }),
      );
    }

    testWidgets('press a button that is enabled later on', (tester) async {
      var pressed = 0;
      Future<void> pump({required bool isEnabled}) => tester.pumpWidget(
            app(
              tooltip(
                triggerMode: TooltipTriggerMode.tap,
                child: TextButton(
                  onPressed: isEnabled ? () => pressed++ : null,
                  child: const Text('Target'),
                ),
              ),
            ),
          );
      await pump(isEnabled: false);
      await pump(isEnabled: true);
      tester.semantics.tap(nodeWith('Target'));
      await tester.pumpAndSettle();
      expect(pressed, 1);
      expect(contentFinder, findsNothing);
    });

    testWidgets('can dismiss from the content', (tester) async {
      await tester.pumpWidget(app(tooltip()));
      tester.semantics.longPress(nodeWith('Target'));
      await tester.pumpAndSettle();
      tester.semantics.dismiss(nodeWith('Content'));
      await tester.pumpAndSettle();
      expect(contentFinder, findsNothing);
      expect(dismissed, 1);
    });

    testWidgets('do not keep a tooltip above another page', (tester) async {
      await pumpSecondPage(tester, tooltip());
      tester.semantics.longPress(nodeWith('Target'));
      await tester.pumpAndSettle();
      expect(contentFinder, findsOneWidget);

      navigatorKey.currentState!
          .push(MaterialPageRoute<void>(builder: (_) => const Scaffold()))
          .ignore();
      await tester.pumpAndSettle();
      expect(contentFinder, findsNothing);
      expect(dismissed, 1);
    });

    testWidgets('only reach the content of a modal tooltip', (tester) async {
      await tester.pumpWidget(
        app(
          tooltip(
            isModal: true,
            tooltipContent: Column(
              key: contentKey,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Content'),
                TextButton(onPressed: () {}, child: const Text('Button')),
              ],
            ),
          ),
        ),
      );
      tester.semantics.tap(nodeWith('Target'));
      await tester.pumpAndSettle();
      expect(contentFinder, findsOneWidget);

      // The content comes first, so that it is what gets the focus.
      expect(
        tester.semantics
            .simulatedAccessibilityTraversal()
            .map((node) => node.label)
            .where((label) => label.isNotEmpty),
        ['Content', 'Button', 'Dismiss'],
      );

      tester.semantics.tap(nodeWith('Dismiss'));
      await tester.pumpAndSettle();
      expect(contentFinder, findsNothing);
      expect(nodeWith('Target'), findsOne);
    });

    testWidgets(
        'cannot dismiss a modal tooltip '
        'with barrierDismissible: false', (tester) async {
      await tester.pumpWidget(
        app(tooltip(isModal: true, barrierDismissible: false)),
      );
      await show(tester);
      expect(nodeWith('Target'), findsNothing);
      expect(nodeWith('Content'), findsOne);
      expect(nodeWith('Dismiss'), findsNothing);
      expect(find.semantics.byAction(SemanticsAction.dismiss), findsNothing);
    });
  });

  group('the escape key', () {
    testWidgets('closes a hovered tooltip', (tester) async {
      await tester.pumpWidget(app(tooltip()));
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(tester.getCenter(find.text('Target')));
      await tester.pumpAndSettle();
      expect(contentFinder, findsOneWidget);

      expect(await tester.sendKeyEvent(LogicalKeyboardKey.escape), isTrue);
      // It does not wait before it fades out.
      await tester.pump();
      await tester.pump(kFadeOut);
      await tester.pump();
      expect(contentFinder, findsNothing);
      expect(dismissed, 1);

      // Without a tooltip, the key is not used anymore.
      expect(await tester.sendKeyEvent(LogicalKeyboardKey.escape), isFalse);
    });

    for (final barrierDismissible in [true, false]) {
      testWidgets(
        '${barrierDismissible ? 'closes' : 'does not close'} a modal tooltip '
        'with barrierDismissible: $barrierDismissible',
        (tester) async {
          await tester.pumpWidget(
            app(tooltip(isModal: true, barrierDismissible: barrierDismissible)),
          );
          await show(tester);
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
          expect(
            contentFinder,
            barrierDismissible ? findsNothing : findsOneWidget,
          );
        },
      );
    }

    testWidgets('closes the tooltip before the dialog of the target', (
      tester,
    ) async {
      await pumpSecondPage(tester, const Text('Page'));
      showDialog<void>(
        context: navigatorKey.currentContext!,
        builder: (_) => Dialog(child: tooltip()),
      ).ignore();
      await tester.pumpAndSettle();
      await show(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(contentFinder, findsNothing);
      expect(find.text('Target'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Target'), findsNothing);
      expect(find.text('Page'), findsOneWidget);
    });

    testWidgets('works if nothing has the focus', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Overlay.wrap(child: Center(child: tooltip())),
        ),
      );
      await show(tester);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      // Other keys are left to the app.
      expect(await tester.sendKeyEvent(LogicalKeyboardKey.enter), isFalse);
      expect(await tester.sendKeyEvent(LogicalKeyboardKey.escape), isTrue);
      await tester.pumpAndSettle();
      expect(contentFinder, findsNothing);
      expect(dismissed, 1);
    });

    testWidgets('is ignored once the tooltip is removed', (tester) async {
      await tester.pumpWidget(app(tooltip()));
      await show(tester);
      await tester.pumpWidget(app(const Text('Other')));
      await tester.pumpAndSettle();
      expect(await tester.sendKeyEvent(LogicalKeyboardKey.escape), isFalse);
    });
  });

  group('the back button', () {
    for (final barrierDismissible in [true, false]) {
      testWidgets(
          'closes a modal tooltip and then the page '
          '(barrierDismissible: $barrierDismissible)', (tester) async {
        await pumpSecondPage(
          tester,
          tooltip(isModal: true, barrierDismissible: barrierDismissible),
        );
        await show(tester);

        await pressBack(tester);
        expect(contentFinder, findsNothing);
        expect(dismissed, 1);
        expect(find.text('Target'), findsOneWidget);

        await pressBack(tester);
        expect(find.text('First page'), findsOneWidget);
        expect(dismissed, 1);
      });
    }

    testWidgets('closes a tooltip opened by a screen reader', (tester) async {
      await pumpSecondPage(tester, tooltip());
      tester.semantics.longPress(nodeWith('Target'));
      await tester.pumpAndSettle();
      await pressBack(tester);
      expect(contentFinder, findsNothing);
      expect(find.text('Target'), findsOneWidget);
    });

    testWidgets('leaves the page of another tooltip', (tester) async {
      await pumpSecondPage(tester, tooltip());
      await show(tester);
      await pressBack(tester);
      expect(contentFinder, findsNothing);
      expect(find.text('First page'), findsOneWidget);
    });

    testWidgets('is only requested from the system while it is needed', (
      tester,
    ) async {
      final canHandlePop = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) =>
              NotificationListener<NavigationNotification>(
            onNotification: (notification) {
              canHandlePop.add(notification.canHandlePop);
              return false;
            },
            child: child!,
          ),
          home: Center(child: tooltip(isModal: true)),
        ),
      );
      canHandlePop.clear();
      // The app has a single page, so back would close the app otherwise.
      await show(tester);
      await tester.pump();
      expect(canHandlePop.last, isTrue);
      await pressBack(tester);
      expect(contentFinder, findsNothing);
      expect(canHandlePop.last, isFalse);
    });

    testWidgets('does not change Navigator.pop in the content', (tester) async {
      await pumpSecondPage(
        tester,
        tooltip(
          isModal: true,
          tooltipContent: TextButton(
            key: contentKey,
            onPressed: () => navigatorKey.currentState!.pop(),
            child: const Text('Leave'),
          ),
        ),
      );
      await show(tester);
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      expect(find.text('First page'), findsOneWidget);
      expect(contentFinder, findsNothing);
    });

    testWidgets('works together with a PopScope of the page', (tester) async {
      final popped = <bool>[];
      await pumpSecondPage(
        tester,
        PopScope<Object?>(
          onPopInvokedWithResult: (didPop, _) => popped.add(didPop),
          child: tooltip(isModal: true),
        ),
      );
      await show(tester);
      await pressBack(tester);
      expect(contentFinder, findsNothing);
      expect(popped, [false]);
      await pressBack(tester);
      expect(popped, [false, true]);
      expect(find.text('First page'), findsOneWidget);
    });
  });

  testWidgets('an AlignedTooltipEntry supports all of them', (tester) async {
    await pumpSecondPage(
      tester,
      AlignedTooltipArea(
        builder: (context, tooltip, scrim) => Stack(
          children: [
            Center(
              child: AlignedTooltipEntry(
                controller: controller,
                isModal: true,
                content: const Text('Content', key: contentKey),
                child: const Text('Target'),
              ),
            ),
            scrim,
            tooltip,
          ],
        ),
      ),
    );

    Future<void> open() async {
      tester.semantics.tap(nodeWith('Target'));
      await tester.pumpAndSettle();
      expect(contentFinder, findsOneWidget);
      expect(nodeWith('Target'), findsNothing);
    }

    await open();
    tester.semantics.tap(nodeWith('Dismiss'));
    await tester.pumpAndSettle();
    expect(contentFinder, findsNothing);

    await open();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(contentFinder, findsNothing);

    await open();
    await pressBack(tester);
    expect(contentFinder, findsNothing);
    expect(find.text('Target'), findsOneWidget);
  });
}
