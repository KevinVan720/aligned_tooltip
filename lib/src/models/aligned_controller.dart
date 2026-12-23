import 'package:aligned_tooltip/aligned_tooltip.dart';
import 'package:flutter/foundation.dart';

/// Whether a tooltip is shown or hidden.
enum TooltipStatus {
  /// The tooltip is shown.
  isShowing,

  /// The tooltip is hidden.
  isHidden,
}

/// Shows and hides a tooltip programmatically.
///
/// The [value] of the controller is the [TooltipStatus] of the tooltip it is
/// attached to. Pass it to [AlignedTooltip.controller] or
/// [AlignedTooltipEntry.controller] to show and hide that tooltip
/// programmatically. The controller must be disposed by its owner.
class AlignedTooltipController extends ValueNotifier<TooltipStatus> {
  /// Creates a controller.
  ///
  /// The [value] is [TooltipStatus.isHidden] by default. It only is what the
  /// controller reports at first, and does not show the tooltip. To show a
  /// tooltip right away, call [showTooltip] after the first frame.
  AlignedTooltipController({TooltipStatus? value})
      : super(value ?? TooltipStatus.isHidden);

  ShowTooltip? _showTooltip;
  HideTooltip? _hideTooltip;
  bool _isDisposed = false;

  /// Shows the tooltip.
  ///
  /// Completes when the tooltip is fully visible, or if it is hidden before
  /// that: the last call of [showTooltip] or [hideTooltip] wins, and the user
  /// can dismiss the tooltip as well. The [value] tells which one it is.
  ///
  /// This can be used as a callback, for example as the `onPressed` of a button,
  /// also before the controller is attached to a tooltip. Throws a [StateError]
  /// if it is not attached to one when it is called.
  ShowTooltip get showTooltip => _callShowTooltip;

  /// Hides the tooltip.
  ///
  /// Completes when the tooltip is fully hidden, or if it is shown again before
  /// that.
  ///
  /// This can be used as a callback, like [showTooltip].
  HideTooltip get hideTooltip => _callHideTooltip;

  // Always the same functions, whatever the controller is attached to. The
  // widget that uses them as callbacks is often built before the tooltip.
  Future<void> _callShowTooltip({
    bool immediately = false,
    bool autoClose = false,
  }) =>
      (_showTooltip ?? _throwNotAttached())(
        immediately: immediately,
        autoClose: autoClose,
      );

  Future<void> _callHideTooltip({bool immediately = false}) =>
      (_hideTooltip ?? _throwNotAttached())(immediately: immediately);

  Never _throwNotAttached() => throw StateError(
        'This controller has not been attached to a tooltip yet.',
      );

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}

/// Sets the [AlignedTooltipController.value]. Called by the tooltip that uses
/// the [controller].
///
/// An open tooltip is only hidden after it was removed from the page. The
/// [controller] can be disposed by then.
void updateStatus(AlignedTooltipController controller, TooltipStatus status) {
  if (!controller._isDisposed) {
    controller.value = status;
  }
}

/// Sets what [AlignedTooltipController.showTooltip] and
/// [AlignedTooltipController.hideTooltip] do. Called by the tooltip that uses
/// the [controller].
void attachController(
  AlignedTooltipController controller, {
  required ShowTooltip showTooltip,
  required HideTooltip hideTooltip,
}) {
  controller
    .._showTooltip = showTooltip
    .._hideTooltip = hideTooltip;
}
