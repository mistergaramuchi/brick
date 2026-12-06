import 'package:flutter/widgets.dart';

import 'brick_state.dart';

class BrickScope extends InheritedNotifier<BrickState> {
  const BrickScope({super.key, required BrickState state, required super.child})
    : super(notifier: state);

  static BrickState watch(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<BrickScope>();
    assert(scope != null, 'No BrickScope found in context');
    return scope!.notifier!;
  }

  static BrickState read(BuildContext context) {
    final element = context
        .getElementForInheritedWidgetOfExactType<BrickScope>();
    final scope = element?.widget as BrickScope?;
    assert(scope != null, 'No BrickScope found in context');
    return scope!.notifier!;
  }
}
