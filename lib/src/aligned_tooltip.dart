import 'dart:async';

import 'package:aligned_tooltip/aligned_tooltip.dart';
import 'package:aligned_tooltip/src/models/aligned_controller.dart';
import 'package:aligned_tooltip/src/models/target_information.dart';
import 'package:aligned_tooltip/src/positioned_tooltip.dart';
import 'package:aligned_tooltip/src/tooltip_bubble.dart';
import 'package:aligned_tooltip/src/tooltip_trigger_semantics.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

part 'aligned_tooltip_entry.dart';

/// Signature of [AlignedTooltipController.showTooltip].
///
/// If `immediately` is true, the tooltip is shown on the next frame instead of
/// after [AlignedTooltipInterface.waitDuration].
typedef ShowTooltip = Future<void> Function({
  bool immediately,

  /// If set to true, this will set the timer for the tooltip to close.
  bool autoClose,
});

/// Signature of [AlignedTooltipController.hideTooltip].
///
/// If `immediately` is true, the tooltip is removed without waiting and
/// without a fade out animation.
typedef HideTooltip = Future<void> Function({bool immediately});

/// {@macro aligned_tooltip.overlay.constructor}
///
/// The tooltip is inserted in the closest [Overlay] (for example the one of
/// the [Navigator] of a [MaterialApp]). Use [AlignedTooltipEntry] together
/// with an [AlignedTooltipArea] to place the tooltip somewhere else in the
/// widget tree.
///
/// {@tool snippet}
///
/// ```dart
/// AlignedTooltip(
///   preferredDirection: AxisDirection.up,
///   content: const Padding(
///     padding: EdgeInsets.all(8.0),
///     child: Text('Some helpful text'),
///   ),
///   child: const Icon(Icons.info),
/// )
/// ```
/// {@end-tool}
class AlignedTooltip extends StatefulWidget implements AlignedTooltipInterface {
  /// Creates a tooltip that shows [content] next to [child].
  ///
  /// By default the tooltip is shown when [child] is long pressed or hovered
  /// with a mouse, below [child] if there is enough space and above it
  /// otherwise.
  const AlignedTooltip({
    super.key,
    required this.content,
    required this.child,
    this.onDismiss,
    this.onShow,
    this.controller,
    this.isModal = false,
    this.waitDuration,
    this.showDuration,
    this.triggerMode,
    this.barrierDismissible = true,
    this.barrierColor = Colors.transparent,
    this.barrierBuilder,
    this.enableFeedback,
    this.hoverShowDuration,
    this.fadeInDuration = const Duration(milliseconds: 150),
    this.fadeOutDuration = const Duration(milliseconds: 75),
    this.preferredDirection = AxisDirection.down,
    this.curve = Curves.easeInOut,
    this.reverseCurve = Curves.easeInOut,
    this.margin = const EdgeInsets.all(8.0),
    this.offset = 0.0,
    this.elevation = 4.0,
    this.borderRadius = const BorderRadius.all(Radius.circular(6)),
    this.borderSide = BorderSide.none,
    this.tailLength = 16.0,
    this.tailBaseWidth = 32.0,
    this.tailBuilder = AlignedTooltipInterface.defaultTailBuilder,
    this.animatedTransitionBuilder =
        AlignedTooltipInterface.defaultAnimatedTransitionBuilder,
    this.backgroundColor,
    this.textDirection,
    this.shadow,
    this.showWhenUnlinked = false,
    this.scrollController,
    this.semanticsActionLabel,
  });

  @override
  final AlignedTooltipController? controller;

  @override
  final Widget content;

  @override
  final Widget child;

  @override
  final VoidCallback? onDismiss;

  @override
  final VoidCallback? onShow;

  @override
  final bool isModal;

  @override
  final Duration? waitDuration;

  @override
  final Duration? showDuration;

  @override
  final bool barrierDismissible;

  @override
  final Color barrierColor;

  @override
  final TooltipTriggerMode? triggerMode;

  @override
  final bool? enableFeedback;

  @override
  final Widget Function(BuildContext, Animation<double>, VoidCallback)?
  barrierBuilder;

  @override
  final Duration? hoverShowDuration;

  @override
  final AxisDirection preferredDirection;

  @override
  final Duration fadeInDuration;

  @override
  final Duration fadeOutDuration;

  @override
  final Curve curve;

  @override
  final Curve reverseCurve;

  @override
  final EdgeInsetsGeometry margin;

  @override
  final double offset;

  @override
  final double elevation;

  @override
  final BorderRadiusGeometry borderRadius;

  @override
  final BorderSide borderSide;

  @override
  final double tailLength;

  @override
  final double tailBaseWidth;

  @override
  final TailBuilder tailBuilder;

  @override
  final AnimatedTransitionBuilder animatedTransitionBuilder;

  @override
  final Color? backgroundColor;

  @override
  final TextDirection? textDirection;

  @override
  final Shadow? shadow;

  @override
  final bool showWhenUnlinked;

  @override
  final ScrollController? scrollController;

  @override
  final String? semanticsActionLabel;

  @override
  AlignedTooltipState<OverlayEntry> createState() =>
      _AlignedTooltipOverlayState();
}

class _AlignedTooltipOverlayState extends AlignedTooltipState<OverlayEntry> {
  @override
  OverlayEntry? entry;

  @override
  OverlayEntry? skrim;

  /// Whether another page, dialog, menu, etc. was opened over the page of this
  /// tooltip.
  bool get _isRouteCovered => !(_route?.isCurrent ?? true);

  @override
  BuildContext? get _hostContext => Overlay.maybeOf(context)?.context;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // The navigator inserts new routes below the entries it does not know
    // about: the skrim would stay above the new route and block it. A tooltip
    // opened by a screen reader would stay above it as well, because there is
    // no pointer event that hides it.
    if (_staysOnCoveredRoute) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted && _staysOnCoveredRoute) {
          _hideTooltip(immediately: true);
        }
      });
    }
  }

  bool get _staysOnCoveredRoute =>
      hasEntry && (skrim != null || _openedWithScreenReader) && _isRouteCovered;

  // The skrim would block the route that covers the page of this tooltip.
  @override
  bool get _canBeShown => !widget.isModal || !_isRouteCovered;

  @override
  Widget build(BuildContext context) {
    assert(
      Overlay.maybeOf(context) != null,
      '${widget.runtimeType} require an Overlay widget ancestor for correct operation.',
    );

    return super.build(context);
  }

  @override
  void _createNewEntries() {
    final overlay = Overlay.maybeOf(context);

    if (overlay == null) {
      throw StateError('Cannot find the overlay for the context $context');
    }

    final entryOverlay = OverlayEntry(builder: (context) => _createEntry());
    entry = entryOverlay;

    // In the case of a modal, we enter a skrim overlay to catch taps.
    if (widget.isModal) {
      final skrimOverlay = OverlayEntry(builder: (context) => _createSkrim());
      skrim = skrimOverlay;

      overlay.insert(skrimOverlay);
      overlay.insert(entryOverlay, above: skrimOverlay);
    } else {
      overlay.insert(entryOverlay);
    }
  }

  @override
  void _removeEntries() {
    final entry = this.entry;
    final skrim = this.skrim;
    this.entry = null;
    this.skrim = null;

    // The skrim is removed even if the tooltip is no longer modal: it might
    // have been inserted before [AlignedTooltip.isModal] changed.
    for (final overlayEntry in [entry, skrim]) {
      overlayEntry
        ?..remove()
        ..dispose();
    }
  }

  @override
  void _markEntriesNeedsBuild() {
    // The entries live in the overlay and are not rebuilt when this widget
    // rebuilds. The overlay cannot be marked as dirty during the build of this
    // widget, so it is done right after.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      entry?.markNeedsBuild();
      skrim?.markNeedsBuild();
    });
  }
}

/// This is almost a one to one mapping to [Tooltip]'s state except for the
/// fact it is setup to handle two Tooltip cases. Abstract methods are replaced
/// with implementations that are specific to the tooltip type.
///
/// [T] is the type of the entries inserted in the tree to show the tooltip:
/// [OverlayEntry] for [AlignedTooltip] and [Widget] for [AlignedTooltipEntry].
abstract class AlignedTooltipState<T> extends State<AlignedTooltipInterface> {
  /// Abstract constructor, for the states of [AlignedTooltip] and
  /// [AlignedTooltipEntry].
  AlignedTooltipState();

  /// The entry showing the tooltip content, if any.
  T? get entry;

  /// The entry showing the barrier behind the tooltip, if any.
  T? get skrim;

  /// Whether the tooltip can be shown at the moment.
  bool get _canBeShown => true;

  /// Creates both the tooltip entry and the tooltip entry. How they are
  /// inserted into the tree is dependent on tooltip strategy of using
  /// overlays or widgets.
  // ignore: unused_element
  void _createNewEntries();

  /// Removes the tooltip entry and tooltip entry.
  void _removeEntries();

  /// Rebuilds the visible entries with the current configuration.
  void _markEntriesNeedsBuild();

  /// The context of the widget the tooltip is inserted in: the [Overlay] or
  /// the [AlignedTooltipArea].
  BuildContext? get _hostContext;

  /// Whether this tooltip is currently shown.
  bool get hasEntry => entry != null;

  /// A key derived from the key of the widget, if any.
  Key? get entryKey {
    final key = widget.key;
    return key == null ? null : ValueKey('__entry_${key}__');
  }

  /// A key derived from the key of the widget used for the barrier, if any.
  Key? get skrimKey {
    final key = widget.key;
    return key == null ? null : Key('__skrim_${key}__');
  }

  // All of these are taken from default tooltip
  static const Duration _defaultShowDuration = Duration(milliseconds: 1500);
  static const Duration _defaultHoverShowDuration = Duration(milliseconds: 100);
  static const Duration _defaultWaitDuration = Duration.zero;
  static const TooltipTriggerMode _defaultTriggerMode =
      TooltipTriggerMode.longPress;
  static const bool _defaultEnableFeedback = true;
  static const String _defaultActionLabel = 'Show tooltip';

  late final AnimationController _animationController;
  late final CurvedAnimation _fadeAnimation;
  Timer? _hideTimer;
  Timer? _showTimer;

  /// Whether the tooltip is going to be shown after the current frame.
  bool _showsAfterFrame = false;

  /// Whether the tooltip should hide once it is fully visible.
  bool _autoClose = false;

  /// Whether the tooltip has been fully visible since it was opened.
  bool _wasShown = false;

  /// The callers that wait until the tooltip is shown or hidden. The last call
  /// of [_showTooltip] or [_hideTooltip] wins, and completes the ones that wait
  /// for the opposite.
  final _showRequests = <Completer<void>>[];
  final _hideRequests = <Completer<void>>[];

  /// The pointers that were pressed on the tooltip and not released yet.
  final _contentPointers = <int>{};

  /// Whether a mouse is over the tooltip. Only tracked if
  /// [_closesOnMouseExit] is true.
  bool _isContentHovered = false;

  /// Whether the tooltip closes when the mouse leaves the target.
  bool get _closesOnMouseExit =>
      !widget.isModal && triggerMode != TooltipTriggerMode.manual;

  /// How long the tooltip stays visible after a long press or a tap is
  /// released. Resolved in [build].
  late Duration showDuration;

  /// How long the tooltip stays visible after the mouse exits the target or
  /// after the tooltip is hidden without `immediately`. Resolved in [build].
  late Duration hoverShowDuration;

  /// How long a pointer must hover the target before the tooltip is shown.
  /// Resolved in [build].
  late Duration waitDuration;

  bool _pressActivated = false;

  /// Whether assistive technology, like a screen reader, controls the app.
  bool _isScreenReaderOn = false;

  /// Whether the tooltip was opened by assistive technology, like a screen
  /// reader. It takes time to read and to move to its content, so it stays open
  /// until it is dismissed.
  bool _openedWithScreenReader = false;

  /// Whether the current press on the target closed the tooltip, and should not
  /// open it again.
  bool _pressClosesTooltip = false;

  /// The page this tooltip belongs to, if any.
  ModalRoute<Object?>? _route;

  /// Lets the system back button dismiss the tooltip. Only created if needed.
  _DismissOnBack? _dismissOnBack;

  bool _hasKeyHandlers = false;

  /// Whether the tooltip is visible and not fading out.
  bool get _isOpen =>
      hasEntry && _animationController.status.isForwardOrCompleted;

  /// Whether the user can dismiss the tooltip without using its content.
  bool get _isDismissible => !widget.isModal || widget.barrierDismissible;

  /// The resolved trigger mode. Resolved in [build].
  late TooltipTriggerMode triggerMode;

  /// Whether feedback is provided when the tooltip is triggered. Resolved in
  /// [build].
  late bool enableFeedback;

  /// The value of [AlignedTooltipInterface.barrierDismissible].
  late bool barrierDismissible;

  /// The value of [AlignedTooltipInterface.barrierColor].
  late Color barrierColor;

  /// The value of [AlignedTooltipInterface.barrierBuilder].
  late Widget Function(BuildContext, Animation<double>, VoidCallback)?
  barrierBuilder;

  // These properties are specific to aligned_tooltip
  late AlignedTooltipController _controller;
  bool _hasBindingListeners = false;
  final _layerLink = LayerLink();
  final _placement = TooltipPlacement();

  @override
  void initState() {
    super.initState();
    // Handles global tap gestures.
    if (!widget.isModal) {
      _addBindingListeners();
    }

    _animationController = AnimationController(
      duration: widget.fadeInDuration,
      reverseDuration: widget.fadeOutDuration,
      vsync: const _UnmutedTickerProvider(),
    )..addStatusListener(_handleStatusChanged);
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: widget.curve,
      reverseCurve: widget.reverseCurve,
    );

    _controller = widget.controller ?? AlignedTooltipController();
    _attachController(_controller);
  }

  /// This sucker just gives the controller the newest versions of the
  /// callbacks we have in this state.
  void _attachController(AlignedTooltipController controller) {
    controller.attach(showTooltip: _showTooltip, hideTooltip: _hideTooltip);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // This is called again when the route is covered or uncovered.
    final route = ModalRoute.of(context);
    if (route != _route) {
      _removeDismissOnBack();
      _route = route;
      _updateDismissHandlers();
    }

    // The entries use the theme of this widget.
    _markEntriesNeedsBuild();
  }

  @override
  void didUpdateWidget(covariant AlignedTooltipInterface oldWidget) {
    super.didUpdateWidget(oldWidget);

    final oldController = oldWidget.controller;
    final newController = widget.controller;

    if (oldController != newController) {
      // If we did not have a controller before, we created one that must now
      // be disposed.
      if (oldController == null) {
        _controller.dispose();
      }
      _controller =
          newController ??
          AlignedTooltipController(
            value: hasEntry ? TooltipStatus.isShowing : TooltipStatus.isHidden,
          );
    }

    // Update the functions on our controller
    _attachController(_controller);

    if (oldWidget.isModal != widget.isModal) {
      if (widget.isModal) {
        _removeBindingListeners();
      } else {
        _addBindingListeners();
      }
    }

    _animationController
      ..duration = widget.fadeInDuration
      ..reverseDuration = widget.fadeOutDuration;
    _fadeAnimation
      ..curve = widget.curve
      ..reverseCurve = widget.reverseCurve;

    _updateDismissHandlers();
    _markEntriesNeedsBuild();
  }

  /// Listens to the escape key and the system back button while they can
  /// dismiss the tooltip.
  void _updateDismissHandlers() {
    if (_isOpen && _isDismissible) {
      _addKeyHandlers();
    } else {
      _removeKeyHandlers();
    }

    // Other tooltips are hidden by the pointer or by a timer. The back button
    // should still leave the page while they are visible.
    if (_isOpen && (widget.isModal || _openedWithScreenReader)) {
      final route = _route;
      if (route != null && _dismissOnBack == null) {
        final dismissOnBack = _DismissOnBack(_dismiss);
        _dismissOnBack = dismissOnBack;
        route.registerPopEntry(dismissOnBack);
      }
      _dismissOnBack?.canPopNotifier.value = false;
    } else {
      // It stays registered: the route might be iterating over its entries.
      _dismissOnBack?.canPopNotifier.value = true;
    }
  }

  void _removeDismissOnBack() {
    final dismissOnBack = _dismissOnBack;
    if (dismissOnBack == null) return;

    _dismissOnBack = null;
    _route?.unregisterPopEntry(dismissOnBack);
    dismissOnBack.canPopNotifier.dispose();
  }

  void _addKeyHandlers() {
    if (_hasKeyHandlers) return;

    _hasKeyHandlers = true;

    // This runs before the focused widget and its ancestors handle the key, so
    // that a dialog that contains the target is not closed as well.
    FocusManager.instance.addEarlyKeyEventHandler(_handleKeyEvent);
    // The focus manager does not handle keys if nothing has the focus.
    HardwareKeyboard.instance.addHandler(_handleUnfocusedKeyEvent);
  }

  void _removeKeyHandlers() {
    if (!_hasKeyHandlers) return;

    _hasKeyHandlers = false;
    FocusManager.instance.removeEarlyKeyEventHandler(_handleKeyEvent);
    HardwareKeyboard.instance.removeHandler(_handleUnfocusedKeyEvent);
  }

  KeyEventResult _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape ||
        !_isOpen) {
      return KeyEventResult.ignored;
    }

    _dismiss();
    return KeyEventResult.handled;
  }

  bool _handleUnfocusedKeyEvent(KeyEvent event) {
    return FocusManager.instance.primaryFocus == null &&
        _handleKeyEvent(event) == KeyEventResult.handled;
  }

  void _addBindingListeners() {
    if (_hasBindingListeners) return;

    _hasBindingListeners = true;

    // Listen to global pointer events so that we can hide a tooltip immediately
    // if some other control is clicked on.
    GestureBinding.instance.pointerRouter.addGlobalRoute(_handlePointerEvent);
  }

  void _removeBindingListeners() {
    if (!_hasBindingListeners) return;

    _hasBindingListeners = false;

    GestureBinding.instance.pointerRouter.removeGlobalRoute(
      _handlePointerEvent,
    );
  }

  void _handleStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) {
      _openedWithScreenReader = false;
    }
    _updateDismissHandlers();

    if (status == AnimationStatus.completed) {
      _handleShown();
    } else if (status == AnimationStatus.dismissed && hasEntry) {
      _removeTooltip();
    }
  }

  /// Fades out the tooltip right away, because the user asked for it. Unlike
  /// [_hideTooltip], it does not wait for [hoverShowDuration].
  void _dismiss() {
    _cancelShow();
    cancelHideTimer();
    _pressActivated = false;
    _fadeOut();
  }

  /// Fades out the tooltip. It is removed by [_handleStatusChanged] afterwards.
  void _fadeOut() => _animationController.reverse();

  /// Hides the tooltip if it is currently visible. If [immediately] is true,
  /// the tooltip is removed right away. Otherwise, it fades out after a delay.
  ///
  /// The future completes once the tooltip is completely hidden, or if it is
  /// shown again before that.
  Future<void> _hideTooltip({bool immediately = false}) {
    _cancelShow();

    final delay = _pressActivated ? showDuration : hoverShowDuration;
    _pressActivated = false;

    if (immediately) {
      _removeTooltip();
    }
    if (!hasEntry) {
      return Future<void>.value();
    }

    _hideTimer ??= Timer(delay, _fadeOut);
    return _addTo(_hideRequests);
  }

  /// Shows the tooltip after [waitDuration], or after the current frame if
  /// [immediately] is true.
  ///
  /// The future completes once the tooltip is fully visible, or if it is hidden
  /// before that.
  Future<void> _showTooltip({
    bool immediately = false,

    /// This will usually be only true in the case of a controller requesting
    /// to show the tooltip as a regular pointer event will cause a pointer up
    /// event to be fired, which in turn will set a hide timer.
    bool autoClose = false,
  }) {
    if (!mounted) {
      return Future<void>.value();
    }

    _cancelHide();
    _autoClose = autoClose;

    if (immediately) {
      _showsAfterFrame = true;
      // We add a postFrameCallback here because we need run *after* the global
      // _handlePointerEvent has been called (which happens after every tap
      // event).
      SchedulerBinding.instance
        ..addPostFrameCallback((_) {
          if (_showsAfterFrame) {
            _show();
          }
        })
        // Post frame callbacks do not schedule a frame by themselves.
        ..ensureVisualUpdate();
    } else {
      _showTimer ??= Timer(waitDuration, _show);
    }

    return _addTo(_showRequests);
  }

  void _show() {
    try {
      _ensureVisible();
    } finally {
      if (!hasEntry) {
        // It could not be shown, so there is nothing to wait for.
        _complete(_showRequests);
      }
    }
  }

  /// Shows the tooltip if it is not already visible.
  ///
  /// Completes when the tooltip is fully visible, or if it is hidden before
  /// that. Returns `false` if the tooltip was already visible, or if it can't be
  /// shown.
  Future<bool> ensureTooltipVisible() async {
    final wasVisible = hasEntry;
    _ensureVisible();

    if (!mounted || !hasEntry) {
      return false;
    }
    if (!_animationController.isCompleted) {
      await _addTo(_showRequests);
    }
    return !wasVisible;
  }

  /// Shows the tooltip if it is not already visible, and if it can be shown.
  void _ensureVisible() {
    cancelShowTimer();
    _showsAfterFrame = false;

    if (!mounted || (!hasEntry && !_canBeShown)) {
      return;
    }

    _cancelHide();

    if (!hasEntry) {
      _createNewEntries();
    }

    _animationController.forward();
    if (_animationController.isCompleted) {
      // Without an animation, there is no change of its status.
      _handleShown();
    }
  }

  /// Called when the tooltip is fully visible.
  void _handleShown() {
    if (!_wasShown) {
      _wasShown = true;
      widget.onShow?.call();
      // The callback might have hidden it already.
      if (hasEntry) {
        updateStatus(_controller, TooltipStatus.isShowing);
      }
    }

    _complete(_showRequests);

    if (_autoClose) {
      _hideTooltip();
    }
  }

  /// Removes the tooltip without an animation.
  void _removeTooltip() {
    final wasShowing = hasEntry;
    _removeEntries();
    _handleRemoved(wasShowing: wasShowing);
  }

  /// Called when the entries of the tooltip have been removed.
  void _handleRemoved({required bool wasShowing}) {
    cancelHideTimer();
    _resetContentPointers();
    _wasShown = false;

    // Next time the tooltip is shown, it fades in again.
    if (mounted) {
      _animationController.reset();
    }

    if (wasShowing) {
      widget.onDismiss?.call();
    }

    updateStatus(_controller, TooltipStatus.isHidden);
    _complete(_hideRequests);
  }

  /// Forgets that the tooltip should be shown.
  void _cancelShow() {
    cancelShowTimer();
    _showsAfterFrame = false;
    _autoClose = false;
    _complete(_showRequests);
  }

  /// Forgets that the tooltip should be hidden.
  void _cancelHide() {
    cancelHideTimer();
    _complete(_hideRequests);
  }

  static Future<void> _addTo(List<Completer<void>> requests) {
    final completer = Completer<void>();
    requests.add(completer);
    return completer.future;
  }

  static void _complete(List<Completer<void>> requests) {
    for (final request in requests) {
      request.complete();
    }
    requests.clear();
  }

  /// Cancels the timer that will show the tooltip, if any.
  void cancelShowTimer() {
    _showTimer?.cancel();
    _showTimer = null;
  }

  /// Cancels the timer that will hide the tooltip, if any.
  void cancelHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = null;
  }

  void _handlePointerEvent(PointerEvent event) {
    // The global routes are called after the widgets under the pointer, see
    // [_handleContentPointerDown].
    final isContentPointer = _contentPointers.contains(event.pointer);

    if (event is PointerUpEvent || event is PointerCancelEvent) {
      _contentPointers.remove(event.pointer);

      // While the mouse is over the tooltip, it only closes on exit. A tap can
      // also ask for the tooltip to be shown, see [_showTooltip].
      if (hasEntry &&
          !_openedWithScreenReader &&
          !_showsAfterFrame &&
          !(isContentPointer && _isContentHovered)) {
        _hideTooltip();
      }
    } else if (event is PointerDownEvent) {
      if (hasEntry && !isContentPointer) {
        _hideTooltip(immediately: true);
      }
    }
  }

  /// Keeps the tooltip open while it is pressed, so that its content receives
  /// the whole gesture. [_handlePointerEvent] hides it on release.
  void _handleContentPointerDown(PointerDownEvent event) {
    if (widget.isModal) {
      return;
    }

    _contentPointers.add(event.pointer);
    _keepVisible();
  }

  void _handleContentEnter(PointerEnterEvent event) {
    _isContentHovered = true;
    _keepVisible();
  }

  void _handleContentExit(PointerExitEvent event) {
    _isContentHovered = false;

    // A drag that started on the tooltip hides it on release instead.
    if (_contentPointers.isEmpty) {
      _hideTooltip();
    }
  }

  /// Cancels the pending or ongoing disappearance of the tooltip, if any.
  void _keepVisible() {
    _cancelHide();

    if (_animationController.status == AnimationStatus.reverse) {
      _animationController.forward();
    }
  }

  /// Forgets the pointers on the tooltip, once it is removed.
  void _resetContentPointers() {
    _contentPointers.clear();
    _isContentHovered = false;
  }

  @override
  void deactivate() {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (hasEntry) {
        _hideTooltip(immediately: true);
      }

      _cancelShow();
    });

    super.deactivate();
  }

  @override
  void dispose() {
    _removeBindingListeners();
    _removeKeyHandlers();
    _removeDismissOnBack();
    _cancelShow();
    cancelHideTimer();

    _fadeAnimation.dispose();
    _animationController.dispose();

    // If we've made our own controller because the user's is null, we need to
    // dispose of it.
    if (widget.controller == null) {
      _controller.dispose();
    }

    // The entries are removed after the frame, see [deactivate]. This makes
    // sure they are removed even if they were not shown anymore by then.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _removeEntries();
      _complete(_hideRequests);
    });

    super.dispose();
  }

  /// Called before [_handlePointerEvent] closes the tooltip.
  void _handleTargetPointerDown(PointerDownEvent event) {
    _pressClosesTooltip = _openedWithScreenReader && _isOpen;
  }

  /// Handles a tap or long press on the target.
  ///
  /// This may also come from a screen reader: to long press, TalkBack and
  /// VoiceOver pass the touch on to the app instead of using a semantics action.
  void _handleTargetPress() {
    if (_pressClosesTooltip) {
      return;
    }

    _openedWithScreenReader = _isScreenReaderOn;
    _handlePress();
  }

  void _handlePress() {
    _pressActivated = true;

    if (!hasEntry && enableFeedback) {
      if (triggerMode == TooltipTriggerMode.longPress) {
        Feedback.forLongPress(context);
      } else {
        Feedback.forTap(context);
      }
    }

    _ensureVisible();
  }

  /// Opens the tooltip for assistive technology, or closes it if it is open.
  void _handleSemanticsTrigger() {
    if (_isOpen) {
      _dismiss();
    } else if (widget.isModal) {
      _showTooltip();
    } else {
      _openedWithScreenReader = true;
      _handlePress();
    }
  }

  @override
  Widget build(BuildContext context) {
    _isScreenReaderOn =
        MediaQuery.maybeAccessibleNavigationOf(context) ?? false;

    final tooltipTheme = TooltipTheme.of(context);

    waitDuration =
        widget.waitDuration ??
        tooltipTheme.waitDuration ??
        _defaultWaitDuration;
    showDuration =
        widget.showDuration ??
        tooltipTheme.showDuration ??
        _defaultShowDuration;
    hoverShowDuration =
        widget.hoverShowDuration ??
        widget.showDuration ??
        tooltipTheme.showDuration ??
        _defaultHoverShowDuration;
    triggerMode =
        widget.triggerMode ?? tooltipTheme.triggerMode ?? _defaultTriggerMode;
    enableFeedback =
        widget.enableFeedback ??
        tooltipTheme.enableFeedback ??
        _defaultEnableFeedback;
    barrierDismissible = widget.barrierDismissible;
    barrierColor = widget.barrierColor;
    barrierBuilder = widget.barrierBuilder;

    Widget result;

    if (triggerMode == TooltipTriggerMode.manual) {
      result = widget.child;
    } else {
      final opensOnTap =
          widget.isModal || triggerMode == TooltipTriggerMode.tap;

      result = Listener(
        onPointerDown: _handleTargetPointerDown,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPress: opensOnTap ? null : _handleTargetPress,
          onTap: widget.isModal
              ? _showTooltip
              : opensOnTap
              ? _handleTargetPress
              : null,
          excludeFromSemantics: true,
          child: TooltipTriggerSemantics(
            opensOnTap: opensOnTap,
            actionLabel: widget.semanticsActionLabel ?? _defaultActionLabel,
            onTrigger: _handleSemanticsTrigger,
            child: widget.child,
          ),
        ),
      );

      // The mouse region is always present for non modal tooltips, even
      // without a mouse, so that the subtree is not rebuilt from scratch when
      // a mouse is connected or disconnected.
      if (!widget.isModal) {
        result = MouseRegion(
          onEnter: (PointerEnterEvent event) => _showTooltip(),
          onExit: (PointerExitEvent event) => _hideTooltip(),
          child: result,
        );
      }
    }

    return CompositedTransformTarget(link: _layerLink, child: result);
  }

  Widget _createSkrim() {
    if (barrierBuilder != null) {
      return Container(
        key: skrimKey,
        child: barrierBuilder!(context, _animationController, _hideTooltip),
      );
    }

    // Without an [onTap], the barrier still absorbs the taps.
    Widget barrier = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: barrierDismissible ? _hideTooltip : null,
      excludeFromSemantics: true,
      child: Container(color: barrierColor),
    );

    if (barrierDismissible) {
      barrier = Semantics(
        // After the content, see [_createEntry].
        sortKey: const OrdinalSortKey(1),
        container: true,
        label:
            Localizations.of<MaterialLocalizations>(
              context,
              MaterialLocalizations,
            )?.modalBarrierDismissLabel ??
            'Dismiss',
        textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
        onTap: _dismiss,
        onDismiss: _dismiss,
        child: barrier,
      );
    }

    // The widgets behind the barrier cannot be used by a screen reader either.
    return BlockSemantics(key: skrimKey, child: barrier);
  }

  Widget _createEntry() {
    // This is single use because after we've gotten the size and position,
    // if that child changes then this information will be stale.
    final targetInformation = _getTargetInformation(context);
    final theme = Theme.of(context);
    final textDirection =
        widget.textDirection ??
        Directionality.maybeOf(context) ??
        TextDirection.ltr;
    final defaultShadow = Shadow(
      offset: Offset.zero,
      blurRadius: 0.0,
      color: theme.shadowColor,
    );

    Widget result = Directionality(
      textDirection: textDirection,
      child: Builder(
        builder: (context) {
          final scrollController = widget.scrollController;
          final hitTestBehavior = widget.isModal
              ? HitTestBehavior.deferToChild
              : HitTestBehavior.opaque;
          final wrappedChild = Listener(
            behavior: hitTestBehavior,
            onPointerDown: _handleContentPointerDown,
            child: MouseRegion(
              hitTestBehavior: hitTestBehavior,
              onEnter: _closesOnMouseExit ? _handleContentEnter : null,
              onExit: _closesOnMouseExit ? _handleContentExit : null,
              child: Semantics(
                container: true,
                // A screen reader moves to the content of a modal tooltip, like
                // it does for a dialog, and announces the content of others.
                scopesRoute: widget.isModal,
                explicitChildNodes: widget.isModal,
                liveRegion: !widget.isModal,
                sortKey: widget.isModal ? const OrdinalSortKey(0) : null,
                onDismiss: _isDismissible ? _dismiss : null,
                child: Material(
                  type: MaterialType.transparency,
                  child: widget.content,
                ),
              ),
            ),
          );

          final bubble = widget.animatedTransitionBuilder(
            context,
            _fadeAnimation,
            TooltipBubble(
              placement: _placement,
              targetSize: targetInformation.size,
              offset: widget.offset,
              borderRadius: widget.borderRadius,
              borderSide: widget.borderSide,
              tailBaseWidth: widget.tailBaseWidth,
              tailLength: widget.tailLength,
              tailBuilder: widget.tailBuilder,
              textDirection: textDirection,
              backgroundColor: widget.backgroundColor ?? theme.cardColor,
              shadow: widget.shadow ?? defaultShadow,
              elevation: widget.elevation,
              child: wrappedChild,
            ),
          );

          Widget position(ScrollPosition? scrollPosition) {
            return PositionedTooltip(
              placement: _placement,
              margin: widget.margin,
              targetSize: targetInformation.size,
              target: targetInformation.target,
              offset: widget.offset,
              preferredDirection: widget.preferredDirection,
              tailLength: widget.tailLength,
              textDirection: textDirection,
              scrollPosition: scrollPosition,
              child: bubble,
            );
          }

          if (scrollController == null) {
            return position(null);
          }
          return ListenableBuilder(
            listenable: scrollController,
            builder: (context, _) =>
                position(_getScrollPosition(scrollController)),
          );
        },
      ),
    );

    // The content uses the same theme as the bubble. The other inherited
    // themes of the target, like the [IconTheme] of an app bar, are not meant
    // to be used on the background of the tooltip.
    if (_hasLocalTheme) {
      result = Theme(data: theme, child: result);
    }

    return CompositedTransformFollower(
      showWhenUnlinked: widget.showWhenUnlinked,
      offset: targetInformation.offsetToTarget,
      link: _layerLink,
      child: result,
    );
  }

  /// The position of the scroll view that uses [controller], or null if it is
  /// not known: the controller might not be attached to a scroll view (yet), or
  /// to several ones.
  static ScrollPosition? _getScrollPosition(ScrollController controller) {
    final positions = controller.positions;
    if (positions.length != 1) {
      return null;
    }
    final position = positions.single;
    return position.hasPixels && position.hasContentDimensions
        ? position
        : null;
  }

  /// Whether the target is in a [Theme] that the tooltip is not in.
  bool get _hasLocalTheme {
    final hostContext = _hostContext;

    return hostContext != null &&
        !identical(
          context.findAncestorWidgetOfExactType<Theme>(),
          hostContext.findAncestorWidgetOfExactType<Theme>(),
        );
  }

  /// This assumes the caller itself is the target
  TargetInformation _getTargetInformation(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;

    if (box == null) {
      throw StateError(
        'Cannot find the box for the given object with context $context',
      );
    }

    final targetSize = box.size;
    // The tooltip is laid out in the coordinates of its host, which does not
    // always start at the top left of the screen.
    final target = box.localToGlobal(
      targetSize.center(Offset.zero),
      ancestor: _hostContext?.findRenderObject(),
    );
    final offsetToTarget = Offset(
      -target.dx + targetSize.width / 2,
      -target.dy + targetSize.height / 2,
    );

    return TargetInformation(targetSize, target, offsetToTarget);
  }
}

/// Lets the tooltip fade in and out while the tickers of its page are muted.
///
/// That is the case once another page covers it. The tooltip is above both, so
/// it would stay there in the middle of its animation.
class _UnmutedTickerProvider implements TickerProvider {
  const _UnmutedTickerProvider();

  @override
  Ticker createTicker(TickerCallback onTick) => Ticker(onTick);
}

/// Makes the system back button call [onDismiss] instead of leaving the page
/// while [canPopNotifier] is false.
///
/// Unlike a [LocalHistoryEntry], it does not change what [Navigator.pop] does,
/// which might be called by a button in the tooltip.
class _DismissOnBack extends PopEntry<Object?> {
  _DismissOnBack(this.onDismiss);

  final VoidCallback onDismiss;

  @override
  final ValueNotifier<bool> canPopNotifier = ValueNotifier<bool>(true);

  @override
  void onPopInvokedWithResult(bool didPop, Object? result) {
    if (!didPop && !canPopNotifier.value) {
      onDismiss();
    }
  }
}
