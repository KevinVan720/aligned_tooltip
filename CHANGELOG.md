## [2.0.0] - December 23, 2026

The first stable release for apps that use `package:material_ui`. It has all features and fixes of 0.1.5. From now on, only a new major version can break your code. Apps that use `package:flutter/material.dart` get the same with version 1.0.0.

To upgrade from 0.1.x, change the version in your `pubspec.yaml` to `^2.0.0`. Your code does not have to change, unless it uses one of the internals below.

### Removed

These were public by accident:

* `AlignedTooltipState`. Show a tooltip from code with an `AlignedTooltipController`.
* `InheritedTooltipArea`, `AlignedTooltipArea.of` and `AlignedTooltipArea.maybeOf`.
* `attach`, `defaultShowTooltip` and `defaultHideTooltip` of `AlignedTooltipController`. Its `showTooltip` and `hideTooltip` can't be replaced anymore.
* The typedef `ContentBuilder`, which was not used.

### Changed

* `AlignedTooltipInterface.defaultAnimatedTransitionBuilder` returns a `Widget` instead of a `SingleChildRenderObjectWidget`.

### Added

* The typedef `TailBuilder`, the type of the `tailBuilder`, can be used in your code.
* An `AlignedTooltipEntry` that is not in an `AlignedTooltipArea` explains what is missing, also in release mode.

## [0.1.5] - December 23, 2026

### Fixed

* What is asked for last wins. A tooltip that was shown and hidden in the same frame stayed open, and a tooltip with a `waitDuration` did not come back if the mouse returned while it faded out.
* The futures of `controller.showTooltip` and `controller.hideTooltip` always complete. If the tooltip was dismissed while it faded in, shown again, or removed, they did not, and code after an `await` never ran.
* A tooltip no longer gets stuck above a page that is opened while it is visible. If it was opened with a press, it stayed there until the next tap, and if it was fading in or out, it stayed half transparent.
* A tooltip that is opened by hovering closes soon after the mouse leaves. After a press that was dismissed right away, it stayed for `showDuration`.
* The controller reports `TooltipStatus.isHidden` if an open tooltip is removed from the page.
* `onShow` is not called again if the tooltip is already open.
* `onShow` and `onDismiss` can show or hide the tooltip. Hiding it in `onDismiss` used to overflow the stack.
* The tail of a tooltip on the right only depends on the corners next to it if every corner has a different radius.

Apps that use `package:flutter/material.dart` get the same fixes with version 0.0.6.

## [0.1.4] - December 22, 2026

### Added

* `borderSide` draws a border around the tooltip that follows the bubble and its tail, also with a custom `tailBuilder`. It is painted inside of the edge and on top of the content, and does not change the size of the tooltip. There is no border by default.

Apps that use `package:flutter/material.dart` get the same feature with version 0.0.5.

## [0.1.3] - December 22, 2026

### Fixed

* A tooltip that is opened with a long press while TalkBack or VoiceOver is on stays open until it is dismissed, as documented. It used to close after `showDuration`, because these screen readers pass a long press on to the app as a touch. A second long press closes the tooltip.
* Screen readers stop at a target that is a text or an icon in a card or a list tile. It used to be merged into the card, and TalkBack could not open the tooltip because it long pressed the center of the card.
* The example can be built for Android again. Its Android and iOS folders were too old for current versions of Flutter.

Apps that use `package:flutter/material.dart` get the same features and fixes with version 0.0.4.

## [0.1.2] - December 22, 2026

### Fixed

* Content without an intrinsic size no longer throws, such as a `LayoutBuilder`, a `ListView` or a `GridView`. In release mode, these tooltips did not go to the side where they fit.
* `controller.showTooltip` and `controller.hideTooltip` can be used directly as callbacks, for example `onPressed: controller.showTooltip`. This used to throw if the button was built before the tooltip.
* `animatedTransitionBuilder` is no longer ignored. It animates the bubble together with its tail, and replaces the default fade. If you already pass one, your tooltips will start to use it.
* A `scrollController` that is not attached to a scroll view, or to several ones, no longer throws. It is ignored until it is attached to exactly one.

### Documentation

* Rewrote the README with a recipe for each feature, and the example as a gallery.
* Documented all members, and clarified the parameters of `AlignedTooltip`.

## [0.1.1] - December 21, 2026

### Added

* Screen readers can open tooltips: the target now has a tap or long press action, depending on the `triggerMode` and `isModal`. Activating it again closes the tooltip. If the target is a button, it keeps its own tap action and the tooltip is opened with a long press. A tooltip that was opened this way stays open until it is dismissed, instead of closing after `showDuration`.
* On iOS, where there is no long press action, VoiceOver offers a "Show tooltip" action instead. Use the new `semanticsActionLabel` to translate it.
* If your target is an icon, give it a `semanticLabel`: screen readers now stop at it.
* Screen readers announce the content of a non-modal tooltip when it is shown. For a modal tooltip, they move to its content and cannot reach the page behind the default barrier, like for a dialog.
* The escape key closes a visible tooltip. If the target is in a dialog, the dialog stays open.
* The system back button closes a modal tooltip, or a tooltip opened by a screen reader, instead of leaving the page. `Navigator.pop` still pops the page.

### Fixed

* `barrierDismissible: false` is no longer ignored: tapping the barrier or pressing escape does not close the tooltip. If you use it, make sure that there is another way to close the tooltip, such as a button in its content.

## [0.1.0] - December 21, 2026

### Breaking changes

* Uses `package:material_ui` instead of the deprecated `package:flutter/material.dart`. Tooltips now follow the `Theme` and `TooltipTheme` of apps that use `material_ui`, and not the ones of `package:flutter/material.dart`. If your app has not migrated to `material_ui` yet, keep using 0.0.3, which has the same features and fixes.
* Requires Dart 3.13 and Flutter 3.47 or later.

## [0.0.3] - December 21, 2026

### Fixed

* A modal `AlignedTooltip` no longer blocks a page, dialog or menu that is opened while it is visible. Its invisible barrier used to stay above the new route and catch all the taps. The tooltip is now dismissed (`onDismiss` is called) when its page is covered, and is not shown while its page is covered.
* Tooltips are placed correctly when their `Overlay` does not fill the screen, for example in a nested `Navigator` next to a side bar. The side of the tooltip and its `margin` are now based on the space of that overlay, or of the `AlignedTooltipArea` for an `AlignedTooltipEntry`.
* The actual size of the target is used. Tooltips no longer cover targets such as text that wraps, and no longer throw if the target contains an `Expanded`, a `LayoutBuilder` or a `TextField`.
* The content of a non-modal tooltip can be pressed and scrolled: pressing it no longer closes the tooltip right away. The tooltip closes after the press is released, or when the mouse leaves it.
* A tooltip shown by hovering its target stays open while the mouse is over the tooltip.
* The content uses the `Theme` of the target, like the background of the tooltip already did. Previously a local `Theme` could make the content unreadable.
* Tooltips no longer throw if the target leaves no space on both sides of the preferred axis, for example because it is as wide as the screen. They are placed along the other axis instead.
* Fractional values of `offset` and `tailLength` no longer trigger assertions in debug mode.

### Changed

* `textDirection` is now nullable and defaults to the ambient `Directionality` instead of `TextDirection.ltr`.

## [0.0.2] - October 28, 2026

Requires Dart 3.6 and Flutter 3.27 or later.

### Fixed

* `onShow` is now called, and the controller value set to `TooltipStatus.isShowing`, when the tooltip is shown by a long press or a tap (`triggerMode`). Previously this only happened for hover, modal and controller-triggered tooltips.
* `hoverShowDuration` is no longer ignored: it sets how long the tooltip stays visible after the mouse leaves the target (and after a barrier tap or `hideTooltip()`). It falls back to `showDuration`, then to 100ms, as before.
* Changing the content or any other property of a tooltip while it is visible now updates it.
* Passing a different `controller` after the first build now attaches the new controller, and a controller passed by the app is no longer disposed by the tooltip when the `controller` is later set to null.
* Left and right tooltips near the top or bottom of the screen now respect `margin` (they could be up to `margin / 2` closer to the edge). Asymmetric and directional margins are now applied on the correct sides.
* Connecting or disconnecting a mouse no longer recreates the state of the `child`.
* `showTooltip(immediately: true)` now schedules a frame, so the tooltip appears even when the app is otherwise idle.
* A tooltip shown again after being dismissed immediately (for example by a tap elsewhere) now fades in again, and its `onShow` is no longer called after it was dismissed.
* `onDismiss` is no longer called when hiding a tooltip that is not shown.
* Haptic and acoustic feedback is provided as soon as the tooltip is triggered instead of after the fade in animation, and no longer uses a `BuildContext` after it was unmounted.
* Fixed exceptions when a tooltip is disposed while it is about to be shown, or when its controller is used after the tooltip was disposed.
* Fixed memory leaks: overlay entries, animations and the notifiers of `AlignedTooltipArea` are now disposed.
* Changing `isModal` while a modal tooltip is visible no longer leaves its barrier on screen.
* Changes to `fadeInDuration`, `fadeOutDuration`, `curve` and `reverseCurve` are now applied.
* `AlignedTooltipArea` / `AlignedTooltipEntry`:
  * Rebuilding an entry that is not shown no longer inserts an invisible tooltip and barrier that block the taps in the area.
  * Disposing an entry (for example when it is scrolled out of a list) no longer hides the tooltip of another entry.
  * Non-modal entries no longer insert a barrier. This fixes tooltips that endlessly showed and hid when hovered with a mouse, and taps outside of a non-modal tooltip now reach the widgets below it, like with `AlignedTooltip`.
  * Showing an entry while another entry of the same area is shown now replaces it (`onDismiss` is called for the replaced one). Previously the new tooltip was not shown.

### Changed

* Updated the SDK constraints for Dart 3, and the lints to `flutter_lints` 6.
* Documented the public API and fixed the README examples.
* The example app is now included in the published package.

## [0.0.1] - May 30, 2023

initial release
