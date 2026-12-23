# aligned_tooltip

[![pub package](https://img.shields.io/pub/v/aligned_tooltip.svg)](https://pub.dev/packages/aligned_tooltip)
[![CI](https://github.com/KevinVan720/aligned_tooltip/actions/workflows/ci.yml/badge.svg?branch=1.x)](https://github.com/KevinVan720/aligned_tooltip/actions/workflows/ci.yml)

Tooltips that show any widget, on any side of their target.

| | |
| --- | --- |
| ![A tooltip with a title and a progress bar](https://raw.githubusercontent.com/KevinVan720/aligned_tooltip/main/screenshots/rich_content.png) | ![A modal tooltip with a button, above a dimmed page](https://raw.githubusercontent.com/KevinVan720/aligned_tooltip/main/screenshots/modal.png) |
| ![A tooltip with a scrollable list](https://raw.githubusercontent.com/KevinVan720/aligned_tooltip/main/screenshots/list.png) | ![A colored tooltip with a curved tail on the left of its target](https://raw.githubusercontent.com/KevinVan720/aligned_tooltip/main/screenshots/custom.png) |

* **Any content:** text, buttons, text fields or scrollable lists.
* **Any side:** above, below, left or right, with a fallback to the opposite side when there is no space.
* **Hover, long press, tap or a controller** to open it.
* **Modal tooltips** with a barrier, for menus and onboarding tips.
* **Accessible:** works with screen readers, the escape key and the back button.
* **Follows its target** while the page scrolls.

## Which version to use

| Your app imports | Version |
| --- | --- |
| `package:material_ui/material_ui.dart` (Flutter 3.47 or later) | `aligned_tooltip: ^2.0.0` |
| `package:flutter/material.dart` | `aligned_tooltip: ^1.0.0` |

The two libraries have separate themes, so with the wrong version the tooltips do not use the theme of your app.

This page describes 1.0. It has the same features and fixes as 2.0.

## Getting started

Wrap the target in an `AlignedTooltip` and give it some `content`:

```dart
import 'package:aligned_tooltip/aligned_tooltip.dart';

AlignedTooltip(
  content: const Padding(
    padding: EdgeInsets.all(8),
    child: Text('13.5 GB of 15 GB used'),
  ),
  child: const Icon(Icons.info_outline, semanticLabel: 'Storage details'),
)
```

By default, the tooltip opens when the target is hovered with a mouse or long pressed. Phone emulators do not support hovering, so use a browser or a desktop app to try it.

## Recipes

### Open it with a tap

```dart
AlignedTooltip(
  triggerMode: TooltipTriggerMode.tap,
  preferredDirection: AxisDirection.right,
  content: ...,
  child: ...,
)
```

The tooltip closes after `showDuration`, or with a tap anywhere else. Without a `triggerMode`, the one of the ambient `TooltipTheme` is used.

### Keep it open until it is dismissed

With `isModal`, the tooltip behaves like a dialog. It opens with a tap and closes when the user taps the barrier behind it, presses escape or goes back. It also closes when another page, dialog or menu opens.

```dart
AlignedTooltip(
  isModal: true,
  barrierColor: Colors.black38,
  content: ...,
  child: ...,
)
```

Set `barrierDismissible` to false if a tap on the barrier or the escape key should not close it. Put a button in the content that closes the tooltip in that case.

### Open and close it from your code

```dart
class _OnboardingState extends State<Onboarding> {
  final _controller = AlignedTooltipController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlignedTooltip(
      controller: _controller,
      isModal: true,
      triggerMode: TooltipTriggerMode.manual,
      content: TextButton(
        onPressed: _controller.hideTooltip,
        child: const Text('Got it'),
      ),
      child: FilledButton(
        onPressed: _controller.showTooltip,
        child: const Text('Start'),
      ),
    );
  }
}
```

To open a tooltip together with its page, call `showTooltip` after the first frame.

`showTooltip` and `hideTooltip` return a `Future` that completes when the tooltip is open or closed. If you show and hide it in quick succession, the last call wins.

The controller is a `ValueNotifier` of the `TooltipStatus`, so you can listen to it. If you only want to know when the tooltip opens or closes, use the `onShow` and `onDismiss` callbacks.

### Use buttons and lists in the content

A tooltip that is not modal stays open while its content is pressed or scrolled, and while the mouse is over it. A tap on the content closes it afterwards, except with a mouse. Use `isModal` if it should stay open.

Give lists a height, or set `shrinkWrap`:

```dart
AlignedTooltip(
  isModal: true,
  content: SizedBox(
    width: 200,
    height: 220,
    child: ListView(children: ...),
  ),
  child: ...,
)
```

### Change how it looks

```dart
AlignedTooltip(
  backgroundColor: Colors.indigo,
  borderRadius: BorderRadius.circular(12),
  borderSide: const BorderSide(color: Colors.white, width: 2),
  elevation: 8,
  tailLength: 12,
  tailBaseWidth: 24,
  tailBuilder: AlignedTooltipInterface.defaultBezierTailBuilder,
  animatedTransitionBuilder: (context, animation, child) =>
      ScaleTransition(scale: animation, child: child),
  content: ...,
  child: ...,
)
```

* `borderSide` follows the edge of the bubble and the tail. It is painted inside of that edge, on top of the content, so give the content a padding of at least the width of the border.
* `tailBuilder` returns the path of the tail. The one above is curved. For your own, you get the tip and the two points where the tail meets the bubble:

  ```dart
  Path buildTail(Offset tip, Offset point2, Offset point3) {
    return Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(point2.dx, point2.dy)
      ..lineTo(point3.dx, point3.dy)
      ..close();
  }
  ```

* `animatedTransitionBuilder` animates the bubble together with its tail. The default is a fade. `fadeInDuration`, `fadeOutDuration`, `curve` and `reverseCurve` apply to any transition.
* Set `tailLength` to 0 to hide the tail, and use `offset` to add space between the target and the tooltip.

### Use the hidden part of a scroll view

Tooltips follow their target when it scrolls. If you also pass the `ScrollController` of the list as `scrollController`, the hidden part of the list counts as space for the tooltip. It may then go beyond the edge of the screen, where the user can scroll to.

### Show it below an app bar

An `AlignedTooltip` is above everything else. With an `AlignedTooltipArea`, you decide where in the widget tree the tooltips go. Use an `AlignedTooltipEntry` for the tooltips in that area:

```dart
Scaffold(
  appBar: AppBar(title: const Text('It goes under me')),
  body: AlignedTooltipArea(
    builder: (context, tooltip, scrim) => Stack(
      fit: StackFit.expand,
      children: [
        ListView(
          children: [
            AlignedTooltipEntry(
              isModal: true,
              content: ...,
              child: ...,
            ),
          ],
        ),
        // The barrier of modal tooltips.
        scrim,
        tooltip,
      ],
    ),
  ),
)
```

An area shows one tooltip at a time.

<img src="https://raw.githubusercontent.com/KevinVan720/aligned_tooltip/main/screenshots/scrolling_example.gif" width="320" alt="A tooltip that scrolls below the app bar"/>

## Accessibility

* Screen readers can open the tooltip with a tap or long press action on the `child`, and close it by using the action again. The content of a non-modal tooltip is announced. For a modal tooltip, the screen reader moves to the content.
* Use `isModal` if the content has buttons. The content of other tooltips comes after the rest of the page, so it is hard to reach with a screen reader.
* If the `child` is a button that can be tapped, it keeps its own action and the tooltip is opened with a long press. No action is added if the `child` contains several buttons, a link or a text field, or with `TooltipTriggerMode.manual`. Your app has to provide another way to read the content in that case.
* VoiceOver on iOS has no long press action, so a "Show tooltip" action is added there instead. This name is not translated: set `semanticsActionLabel` if your app supports other languages.
* If the `child` is an icon, give it a `semanticLabel`. Otherwise, screen readers cannot tell what it is.
* The escape key closes the tooltip, unless it is modal and `barrierDismissible` is `false`.
* The system back button closes a modal tooltip instead of leaving the page.

If you use a `barrierBuilder`, give your barrier a semantic label, for example with a `Semantics` widget.

## More

* The [example](https://github.com/KevinVan720/aligned_tooltip/tree/1.x/example) has a runnable demo of each recipe.
* The [API reference](https://pub.dev/documentation/aligned_tooltip/1.0.0/) describes all parameters.
* Issues and pull requests are welcome on [GitHub](https://github.com/KevinVan720/aligned_tooltip/issues).

This package started as a fork of [just_the_tooltip](https://pub.dev/packages/just_the_tooltip).
