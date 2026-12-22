import 'package:flutter/widgets.dart';

/// Where the target of a tooltip is, relative to the host of the tooltip.
@immutable
class TargetInformation {
  /// Creates the information about a target.
  const TargetInformation(this.size, this.target, this.offsetToTarget);

  /// The size of the target.
  final Size size;

  /// The center of the target.
  final Offset target;

  /// The offset from the top left corner of the target to the one of the host.
  final Offset offsetToTarget;
}
