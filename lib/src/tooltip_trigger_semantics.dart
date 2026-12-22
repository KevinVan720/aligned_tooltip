import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lets assistive technology, like a screen reader, open the tooltip of
/// [child] by calling [onTrigger].
///
/// This adds an action to the semantics of [child] instead of a semantics node
/// around it: a button always has its own node, and a screen reader would stop
/// at the unlabeled node around it as well.
///
///  * If [child] is a text, an icon or an image, it can be tapped or long
///    pressed, depending on [opensOnTap].
///  * If [child] is or contains a button that can be tapped, that does not
///    change. The tooltip is opened with a long press.
///  * Flutter does not support long presses with VoiceOver on iOS. A custom
///    action named [actionLabel] is added there as well.
///  * If [child] contains more than one button, or for example a link or a text
///    field, no action is added. They could not be used separately otherwise.
class TooltipTriggerSemantics extends SingleChildRenderObjectWidget {
  /// Creates a widget that adds an action that calls [onTrigger] to [child].
  const TooltipTriggerSemantics({
    super.key,
    required this.opensOnTap,
    required this.actionLabel,
    required this.onTrigger,
    required super.child,
  });

  /// Whether the tooltip opens with a tap instead of a long press.
  final bool opensOnTap;

  /// The name of the action on platforms without a long press action.
  final String actionLabel;

  /// Opens or closes the tooltip.
  final VoidCallback onTrigger;

  @override
  RenderTooltipTriggerSemantics createRenderObject(BuildContext context) {
    return RenderTooltipTriggerSemantics(
      opensOnTap: opensOnTap,
      actionLabel: actionLabel,
      onTrigger: onTrigger,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderTooltipTriggerSemantics renderObject,
  ) {
    renderObject
      ..opensOnTap = opensOnTap
      ..actionLabel = actionLabel
      ..onTrigger = onTrigger;
  }
}

/// The render object of [TooltipTriggerSemantics].
class RenderTooltipTriggerSemantics extends RenderProxyBox {
  /// Creates a render object that adds an action to the semantics of its child.
  RenderTooltipTriggerSemantics({
    required bool opensOnTap,
    required String actionLabel,
    required this.onTrigger,
  })  : _opensOnTap = opensOnTap,
        _actionLabel = actionLabel;

  /// Opens or closes the tooltip.
  VoidCallback onTrigger;

  /// Whether the tooltip opens with a tap instead of a long press.
  bool get opensOnTap => _opensOnTap;
  bool _opensOnTap;
  set opensOnTap(bool value) {
    if (_opensOnTap == value) return;
    _opensOnTap = value;
    markNeedsSemanticsUpdate();
  }

  /// The name of the action on platforms without a long press action.
  String get actionLabel => _actionLabel;
  String _actionLabel;
  set actionLabel(String value) {
    if (_actionLabel == value) return;
    _actionLabel = value;
    markNeedsSemanticsUpdate();
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);

    final target = _TargetSemantics.of(this);
    if (target.isComplex) {
      return;
    }

    // The target always gets its own node. Otherwise, it would be merged into a
    // card or a list tile around it. The tap action of the tile would be lost,
    // and TalkBack would long press the center of the card instead of the
    // target: it uses a touch for that and not the semantics action.
    if (opensOnTap && target.onTap == null) {
      config
        ..onTap = _handleTap
        ..isSemanticBoundary = true;
    } else if (!target.hasLongPress) {
      config
        ..onLongPress = _handleTrigger
        ..isSemanticBoundary = true;
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        config.customSemanticsActions = {
          CustomSemanticsAction(label: actionLabel): _handleTrigger,
        };
      }
    } else {
      return;
    }

    if (target.hasNode) {
      config.isMergingSemanticsOfDescendants = true;
    }
  }

  void _handleTrigger() => onTrigger();

  void _handleTap() {
    // The semantics of this object are not updated if a button is enabled later
    // on, but tapping it must not open the tooltip from then on.
    final onTap = _TargetSemantics.of(this).onTap;
    if (onTap != null) {
      onTap(null);
    } else {
      onTrigger();
    }
  }
}

/// What the descendants of a [RenderTooltipTriggerSemantics] add to the
/// semantics tree.
class _TargetSemantics {
  _TargetSemantics.of(RenderTooltipTriggerSemantics trigger) {
    trigger.visitChildrenForSemantics(_visit);
  }

  /// The actions of a button, which can be merged with the one of the trigger.
  static const _buttonActions = [
    SemanticsAction.tap,
    SemanticsAction.longPress,
    SemanticsAction.focus,
    SemanticsAction.showOnScreen,
    SemanticsAction.didGainAccessibilityFocus,
    SemanticsAction.didLoseAccessibilityFocus,
  ];

  /// Whether there is a descendant with its own semantics node.
  bool hasNode = false;

  /// Whether merging the descendants would make some of them unusable.
  bool isComplex = false;

  /// The tap action of the descendants.
  SemanticsActionHandler? onTap;

  /// Whether a descendant can be long pressed.
  bool hasLongPress = false;

  bool _hasButton = false;

  void _visit(RenderObject object) {
    if (isComplex) {
      return;
    }

    final config = SemanticsConfiguration();
    // ignore: invalid_use_of_protected_member
    object.describeSemanticsConfiguration(config);

    final onTap = config.getActionHandler(SemanticsAction.tap);
    isComplex = config.explicitChildNodes ||
        config.isTextField ||
        (onTap != null && this.onTap != null) ||
        (config.isButton && _hasButton) ||
        SemanticsAction.values.any(
          (action) =>
              !_buttonActions.contains(action) &&
              config.getActionHandler(action) != null,
        );

    hasNode |= config.isSemanticBoundary;
    this.onTap ??= onTap;
    hasLongPress |= config.getActionHandler(SemanticsAction.longPress) != null;
    _hasButton |= config.isButton;

    object.visitChildrenForSemantics(_visit);
  }
}
