import 'package:example/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  /// Scrolls to [finder], taps it and waits until the animations are done.
  Future<void> open(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('rich content is shown on long press', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Storage almost full'), findsNothing);

    await tester.longPress(find.byIcon(Icons.info_outline));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Storage almost full'), findsOneWidget);

    // It closes by itself.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Storage almost full'), findsNothing);
  });

  testWidgets('the buttons in the tooltip can be used', (tester) async {
    await tester.pumpWidget(const MyApp());
    await open(tester, find.text('Feedback'));
    await tester.tap(find.byIcon(Icons.thumb_up_outlined));
    await tester.pump();
    expect(find.text('Thank you!'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('the onboarding tip only closes with its button', (tester) async {
    await tester.pumpWidget(const MyApp());
    final tip = find.textContaining('invite your team');

    await open(tester, find.text('Start'));
    expect(tip, findsOneWidget);

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(tip, findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(tip, findsNothing);
  });

  testWidgets('the outlined tooltip opens with a tap', (tester) async {
    await tester.pumpWidget(const MyApp());
    await open(tester, find.text('Draft'));
    expect(find.text('Saved 5 minutes ago'), findsOneWidget);
  });

  testWidgets('the list in the tooltip can be scrolled', (tester) async {
    await tester.pumpWidget(const MyApp());
    await open(tester, find.text('9 people'));
    expect(find.text('Ada'), findsOneWidget);

    await tester.drag(find.text('Barbara'), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Margaret').hitTestable(), findsOneWidget);
  });

  testWidgets('the custom tooltip pops up', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.scrollUntilVisible(find.byIcon(Icons.celebration), 100);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.celebration));
    await tester.pump(Duration.zero);
    await tester.pump(const Duration(milliseconds: 60));
    final early = tester.getSize(find.text('Pop!'));
    expect(early, isNot(Size.zero));
    final scale = tester.widget<ScaleTransition>(
      find.ancestor(
        of: find.text('Pop!'),
        matching: find.byType(ScaleTransition),
      ),
    );
    expect(scale.scale.value, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
  });

  testWidgets('the direction can be changed', (tester) async {
    await tester.pumpWidget(const MyApp());
    await open(tester, find.text('up'));
    await open(tester, find.text('Target'));
    expect(
      tester.getCenter(find.text('On the side: up')).dy,
      lessThan(tester.getCenter(find.text('Target')).dy),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });

  testWidgets('the event is edited below the app bar', (tester) async {
    await tester.pumpWidget(const MyApp());
    await open(tester, find.text('Open'));
    await tester.tap(find.text('Edit event'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Dinner');
    expect(find.text('Dinner'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
  });
}
