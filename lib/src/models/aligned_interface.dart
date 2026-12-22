import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:aligned_tooltip/src/models/aligned_controller.dart';
import 'package:aligned_tooltip/src/tooltip_bubble.dart';

/// Signature of a function that wraps the [content] of a tooltip.
typedef ContentBuilder = Widget Function(BuildContext context, Widget content);

/// {@template aligned_tooltip.overlay.constructor}
/// A widget that shows a tooltip next to its [child].
///
/// The tooltip is placed on the [preferredDirection] side of the [child], or
/// on the opposite side if its [content] does not fit there. It is dismissed
/// after [showDuration], when the mouse leaves, or by a tap anywhere else.
///
/// If [isModal] is true, the tooltip behaves like a dialog instead: it stays
/// open until the user taps the barrier behind it, presses escape or goes
/// back, or until it is closed with a [controller].
/// {@endtemplate}
///
/// This is the interface implemented by [AlignedTooltip] and
/// [AlignedTooltipEntry].
abstract class AlignedTooltipInterface extends StatefulWidget {
  /// Abstract const constructor, for subclasses.
  const AlignedTooltipInterface({super.key});

  /// The default [animatedTransitionBuilder]: fades the tooltip in and out.
  static SingleChildRenderObjectWidget defaultAnimatedTransitionBuilder(
    BuildContext context,
    Animation<double> animation,
    Widget? child,
  ) {
    return FadeTransition(opacity: animation, child: child);
  }

  /// Draws a linear closed triangle path for the tail.
  static Path defaultTailBuilder(Offset tip, Offset point2, Offset point3) {
    return Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(point2.dx, point2.dy)
      ..lineTo(point3.dx, point3.dy)
      ..close();
  }

  /// Draws a bezier closed triangle path for the tail.
  static Path defaultBezierTailBuilder(
    Offset tip,
    Offset point2,
    Offset point3,
  ) {
    final offsetBetween = Offset(
      lerpDouble(point2.dx, point3.dx, 0.5)!,
      lerpDouble(point2.dy, point3.dy, 0.5)!,
    );

    return Path()
      ..moveTo(tip.dx, tip.dy)
      ..quadraticBezierTo(
        offsetBetween.dx,
        offsetBetween.dy,
        point2.dx,
        point2.dy,
      )
      ..lineTo(point3.dx, point3.dy)
      ..quadraticBezierTo(offsetBetween.dx, offsetBetween.dy, tip.dx, tip.dy)
      ..close();
  }

  /// Shows and hides the tooltip programmatically, and tells whether it is
  /// shown. It must be disposed by its owner.
  AlignedTooltipController? get controller;

  /// The content of the tooltip.
  ///
  /// It can be at most as large as the space on the side of the [child] that it
  /// is placed on. Content that expands, like a [Column] with
  /// [MainAxisSize.max], fills that space. With a [scrollController], the
  /// hidden part of the scroll view counts as space as well.
  ///
  /// The intrinsic size of the content decides on which side it fits. Content
  /// that has no intrinsic size, because it contains a [LayoutBuilder] or a
  /// [ListView] for example, is laid out twice instead.
  ///
  /// The content can be interactive. A tooltip that is not modal stays open
  /// while its content is pressed, and while the mouse is over it if it closes
  /// when the mouse leaves the [child]. Otherwise, a tap on the content closes
  /// it after [hoverShowDuration]. Set [isModal] to true to keep the tooltip
  /// open after a tap on its content.
  ///
  /// The content uses the [Theme] of the [child].
  Widget get content;

  /// The target of the tooltip. It does not need to handle any gestures to show
  /// the tooltip.
  ///
  /// This widget will trigger the tooltip either through an `onTap` in the
  /// `isModal` is true case, or through a long press or a tap (see
  /// [triggerMode]) and a mouse enter event with a `MouseRegion` in the
  /// `isModal` is false case.
  Widget get child;

  /// Called when the tooltip is dismissed either by waiting the specified
  /// [showDuration] or by tapping on the scrim.
  VoidCallback? get onDismiss;

  /// Called when the tooltip is shown, once its fade in animation completed.
  VoidCallback? get onShow;

  /// If true, once the tooltip is opened, it will not close after a set
  /// duration. It stays on the screen until the barrier is tapped or it is
  /// closed in another way.
  bool get isModal;

  /// The length of time that a pointer must hover over a tooltip's widget
  /// before the tooltip will be shown.
  ///
  /// Defaults to 0 milliseconds (tooltips are shown immediately upon hover).
  ///
  /// Copied from [Tooltip]
  Duration? get waitDuration;

  /// The length of time that the tooltip will be shown after a long press
  /// is released or mouse pointer exits the widget.
  ///
  /// Defaults to 1.5 seconds for long press released or 0.1 seconds for mouse
  /// pointer exits the widget. If [hoverShowDuration] is not null, it is used
  /// when the mouse pointer exits the widget instead.
  ///
  /// If null, [TooltipThemeData.showDuration] is used.
  ///
  /// Copied from [Tooltip]
  Duration? get showDuration;

  /// The [TooltipTriggerMode] that will show the tooltip.
  ///
  /// If this property is null, then [TooltipThemeData.triggerMode] is used.
  /// If [TooltipThemeData.triggerMode] is also null, the default mode is
  /// [TooltipTriggerMode.longPress].
  TooltipTriggerMode? get triggerMode;

  /// Whether a modal tooltip can be dismissed by tapping the barrier or by
  /// pressing the escape key.
  ///
  /// Defaults to true. If false, the content should contain a way to close the
  /// tooltip, for example a button that calls
  /// [AlignedTooltipController.hideTooltip]. The system back button dismisses
  /// the tooltip in both cases, like it does for a dialog.
  ///
  /// The barrier absorbs the taps in both cases: the widgets behind it do not
  /// receive them.
  ///
  /// If [barrierBuilder] is not null, that barrier decides what a tap does, and
  /// this only applies to the escape key. Only used when [isModal] is true.
  bool get barrierDismissible;

  /// A widget to be displayed between the tooltip and app's content.
  ///
  /// Defaults to [Colors.transparent].
  ///
  /// If [barrierBuilder] is non-null, barrier color will be ignored.
  Color get barrierColor;

  /// A widget to be displayed between the tooltip and app's content.
  ///
  /// The barrier builder can call the provided void callback to dismiss the
  /// tooltip.
  ///
  /// This is most often a tapable container with a semi-opaque color:
  ///
  /// ```dart
  ///   barrierBuilder: (context, animation, dismissTooltip) {
  ///     return GestureDetector(
  ///       onTap: dismissTooltip,
  ///       child: Container(color: Colors.black38), // black38 has 38% opacity
  ///     );
  ///   },
  /// ```
  ///
  /// If barrier builder is null, a default barrier is built according to
  /// [barrierColor] and [barrierDismissible].
  Widget Function(BuildContext, Animation<double>, VoidCallback)?
  get barrierBuilder;

  /// Whether the tooltip should provide acoustic and/or haptic feedback.
  ///
  /// For example, on Android a tap will produce a clicking sound and a
  /// long-press will produce a short vibration, when feedback is enabled.
  ///
  /// When null, the default value is true.
  ///
  /// See also:
  ///
  ///  * [Feedback], for providing platform-specific feedback to certain actions.
  bool? get enableFeedback;

  /// The length of time that the tooltip stays visible after the mouse
  /// pointer exits the widget.
  ///
  /// This delay is also used when the tooltip is hidden in other ways than a
  /// long press or tap release, for example when the barrier of a modal
  /// tooltip is tapped or when [AlignedTooltipController.hideTooltip] is
  /// called without `immediately`.
  ///
  /// Defaults to [showDuration], or 0.1 seconds if both are null.
  Duration? get hoverShowDuration;

  /// An axis that you want to place the tooltip along. Note that if there
  /// is not enough space on that axis, the layout algorithm might decide to
  /// place it along the opposite axis. If not enough space exists on both
  /// sides, the tooltip is placed on the preferred side and its [content] is
  /// constrained to the available space. If there is no space at all on both
  /// sides, for example because the [child] is as wide as the screen, the
  /// tooltip is placed along the other axis.
  AxisDirection get preferredDirection;

  /// The amount of time the tooltip takes to fade into view after a hover in or
  /// tap event respective of `isModal`.
  Duration get fadeInDuration;

  /// The amount of time the tooltip takes to fade out of view after a hover out
  /// or a tapping of a skrim respective of `isModal`.
  Duration get fadeOutDuration;

  /// The curve of the fade animation.
  Curve get curve;

  /// The reverse curve of the fade animation.
  Curve get reverseCurve;

  /// The margin the tooltip keeps around edges of its box constraints.
  EdgeInsetsGeometry get margin;

  /// The vertical or horizontal offset from the base of the [content] to the
  /// tip of the tail of the tooltip.
  double get offset;

  /// The elevation of the tooltip. This is not directly used in any
  /// material elevation property but rather translated to a canvas shadow.
  double get elevation;

  /// The border radius of the tooltip
  BorderRadiusGeometry get borderRadius;

  /// The border of the tooltip. It follows the edge of the bubble and the tail.
  ///
  /// The border is painted inside of that edge, on top of the [content], and
  /// does not change the size of the tooltip. If the content goes up to the
  /// edge, give it a padding of at least the width of the border.
  /// [BorderSide.strokeAlign] is not used.
  ///
  /// Defaults to [BorderSide.none].
  BorderSide get borderSide;

  /// The length of the tail or the amount of space from the tooltip
  /// target + [offset] to the nearest edge of the tooltip.
  double get tailLength;

  /// The width of the tail where it meets the bubble.
  double get tailBaseWidth;

  /// Defines how the path of the tail is built. The two options currently
  /// provided are the static methods [defaultTailBuilder] and
  /// [defaultBezierTailBuilder], but you may just as easily provide your own.
  TailBuilder get tailBuilder;

  /// Builds the transition that shows and hides the tooltip.
  ///
  /// The animation goes from 0.0 to 1.0 when the tooltip is shown, and back when
  /// it is hidden. It already uses [curve] and [reverseCurve], and takes
  /// [fadeInDuration] and [fadeOutDuration]. The `child` is the whole bubble with
  /// its tail, and has the size of the bubble. It must be part of the returned
  /// widget:
  ///
  /// ```dart
  ///   animatedTransitionBuilder: (context, animation, child) {
  ///     return FadeTransition(
  ///       opacity: animation,
  ///       child: ScaleTransition(scale: animation, child: child),
  ///     );
  ///   },
  /// ```
  ///
  /// Defaults to [defaultAnimatedTransitionBuilder], a fade.
  AnimatedTransitionBuilder get animatedTransitionBuilder;

  /// The background color of the tooltip. This includes the tail.
  ///
  /// Defaults to the [ThemeData.cardColor] of the ambient [Theme].
  Color? get backgroundColor;

  /// The text direction that will `resolve` the [content] of the tooltip, as
  /// well as the [margin] and the [borderRadius].
  ///
  /// Defaults to the ambient [Directionality].
  TextDirection? get textDirection;

  /// The [Shadow.color] and [Shadow.offset] of the shadow behind the tooltip.
  ///
  /// The blur is defined by the [elevation]: [Shadow.blurRadius] is not used.
  ///
  /// Defaults to a shadow of the [ThemeData.shadowColor] of the ambient
  /// [Theme].
  Shadow? get shadow;

  /// Whether the tooltip stays visible when the [child] is not painted anymore,
  /// for example because it was scrolled out of the viewport.
  bool get showWhenUnlinked;

  /// The controller of the scroll view the [child] is in.
  ///
  /// If given, the tooltip can also use the hidden part of the scroll view: it
  /// may go beyond the edge of the screen if the user can scroll there to read
  /// the rest of it.
  ///
  /// It is ignored while it is not attached to exactly one scroll view.
  ScrollController? get scrollController;

  /// The name of the action that shows the tooltip for VoiceOver on iOS.
  ///
  /// VoiceOver has no long press action. If the tooltip is opened with a long
  /// press, or if the [child] is a button that is tapped for something else,
  /// this action is offered instead.
  ///
  /// Defaults to 'Show tooltip'. This is not translated, so set it if your app
  /// supports other languages.
  String? get semanticsActionLabel;
}
