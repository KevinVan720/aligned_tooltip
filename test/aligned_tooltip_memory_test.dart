import 'package:aligned_tooltip/aligned_tooltip.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker/leak_tracker.dart';
import 'package:material_ui/material_ui.dart';

import 'test_utils.dart';

/// An open tooltip listens to every key and pointer of the app. If it did not
/// stop when it is removed, it would stay in memory for good.
void main() {
  for (final isModal in [false, true]) {
    testWidgets('a removed tooltip is not kept in memory (isModal: $isModal)', (
      tester,
    ) async {
      final states = <WeakReference<State>>[];
      for (var i = 0; i < 10; i++) {
        final controller = AlignedTooltipController();
        await tester.pumpWidget(
          app(
            AlignedTooltip(
              key: UniqueKey(),
              controller: controller,
              isModal: isModal,
              content: content(),
              child: target(),
            ),
          ),
        );
        states.add(WeakReference(tester.state(find.byType(AlignedTooltip))));
        controller.showTooltip();
        await tester.pumpAndSettle();
        expect(contentFinder, findsOneWidget);
        // Every other one is still open when it is removed.
        if (i.isEven) {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
          expect(contentFinder, findsNothing);
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        controller.dispose();
      }

      await tester.runAsync(() => forceGC(fullGcCycles: 3));
      final alive = states.where((state) => state.target != null).length;
      // The test itself can hold on to the last one.
      expect(alive, lessThan(3));
    });
  }
}
