import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rx_riverpod/core/rx_riverpod/rx.dart';
import 'package:rx_riverpod/core/rx_riverpod/rx_hook_watcher.dart';
import 'package:rx_riverpod/core/rx_riverpod/rx_subscription.dart';

typedef RxBuilder = Widget Function(WidgetRef ref);

/// `RxHook` is a Flutter `StatefulWidget` that rebuilds its content automatically when any `Rx` variable it "watches" changes.
class RxHook extends ConsumerStatefulWidget {
  final RxBuilder builder;
  final bool eager;
  const RxHook(this.builder, {super.key, this.eager = false});

  @override
  ConsumerState<RxHook> createState() => _RxHookState();
}

class _RxHookState extends ConsumerState<RxHook> implements RxHookWatcher {
  final Set<Rx> _watchedRx = <Rx>{};
  final Set<Rx> _currentBuildRx = <Rx>{};
  // final Map<Rx, void Function(dynamic)> _listenerRefs = {};
  final Map<Rx, RxEvent<dynamic>> _listenerRefs = {};

  // Cache to avoid rebuilding unchanged dependencies
  Set<Rx>? _lastDependencies;
  bool _needsListenerUpdate = true;

  // Debounce rapid rebuilds
  Timer? _rebuildTimer;
  bool _rebuildScheduled = false;

  @override
  void watch(Rx rx) {
    _currentBuildRx.add(rx);
  }

  void _scheduleRebuild() {
    if (!mounted) return;

    if (widget.eager) {
      // Immediate rebuild for critical UI
      if (mounted) setState(() {});
      return;
    }

    // Batched rebuild for performance
    if (!_rebuildScheduled) {
      _rebuildScheduled = true;
      _rebuildTimer?.cancel();
      _rebuildTimer = Timer(const Duration(milliseconds: 16), () {
        _rebuildScheduled = false;
        if (mounted) setState(() {});
      });
    }
  }

  void _updateListeners() {
    if (!_needsListenerUpdate &&
        _lastDependencies != null &&
        _setEquals(_lastDependencies!, _currentBuildRx)) {
      // No change in dependencies, skip expensive operations
      _currentBuildRx.clear();
      return;
    }

    // Fast set operations for listener management
    final toRemove = _watchedRx.difference(_currentBuildRx);
    final toAdd = _currentBuildRx.difference(_watchedRx);

    // Remove old listeners using stored references
    for (final rx in toRemove) {
      final listener = _listenerRefs.remove(rx);
      if (listener != null) {
        // Cast to proper type for removal
        rx.removeListener(listener);
      }
    }

    // Add new listeners with proper type casting
    for (final rx in toAdd) {
      // Create a properly typed listener function
      listener(_) => _scheduleRebuild();
      _listenerRefs[rx] = listener;

      // Cast to RxEvent for the specific Rx type
      rx.listen(listener);
    }

    // Update tracking sets
    _watchedRx.removeAll(toRemove);
    _watchedRx.addAll(toAdd);

    // Cache current dependencies
    _lastDependencies = Set<Rx>.from(_currentBuildRx);
    _currentBuildRx.clear();
    _needsListenerUpdate = false;
  }

  bool _setEquals<T>(Set<T> set1, Set<T> set2) {
    if (set1.length != set2.length) return false;
    return set1.containsAll(set2);
  }

  @override
  void dispose() {
    // Cancel timers
    _rebuildTimer?.cancel();

    // Remove all listeners using stored references
    for (final entry in _listenerRefs.entries) {
      final rx = entry.key;
      final listener = entry.value;
      rx.removeListener(listener);
    }

    // Clear collections
    _watchedRx.clear();
    _currentBuildRx.clear();
    _listenerRefs.clear();
    _lastDependencies?.clear();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    /// Push this watcher to stack (supports nesting)
    Rx.pushWatcher(this);

    Widget built;
    try {
      built = widget.builder(ref);
    } finally {
      /// Always pop watcher, even if builder throws
      Rx.popWatcher();
    }

    /// Update listeners only if dependencies changed
    _updateListeners();

    return built;
  }
}