
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rx_riverpod/core/rx_riverpod/rx_context.dart';
import 'package:rx_riverpod/core/rx_riverpod/rx_hook_watcher.dart';
import 'package:rx_riverpod/core/rx_riverpod/rx_subscription.dart';

/// A simple reactive state management solution for Flutter, inspired by Riverpod
///```dart
///void main() {
///   final counter = 0.rx;
///   final message = "Hello".rx;
///
///   runApp(
///     MaterialApp(
///       home: Scaffold(
///         appBar: AppBar(title: const Text('RxHook Demo')),
///         body: Center(
///           child: Column(
///             mainAxisAlignment: MainAxisAlignment.center,
///             children: [
///               RxHook(
///                     () => Text(
///                   'Counter: ${counter.value}',
///                   style: const TextStyle(fontSize: 30),
///                 ),
///               ),
///               RxHook(
///                     () => Text(
///                   'Message: ${message.value}',
///                   style: const TextStyle(fontSize: 24),
///                 ),
///               ),
///             ],
///           ),
///         ),
///         floatingActionButton: FloatingActionButton(
///           onPressed: () {
///             counter.value++;
///             message.value = "Updated ${counter.value}";
///           },
///           child: const Icon(Icons.add),
///         ),
///       ),
///     ),
///   );
/// }
///```
///
/// `Rx<T>` is a generic class that holds a value of type `T` and notifies its listeners when the value changes.
/// It provides a simple way to make any variable reactive.
///```
class Rx<T> {
  T _value;
  final String? debugLabel;
  final Set<RxEvent<T>> _listeners = <RxEvent<T>>{};

  /// Batch notification system
  static final Set<Rx> _pendingNotifications = <Rx>{};
  static Timer? _batchTimer;
  static const Duration _batchDelay = Duration(milliseconds: 16);

  /// ===== Optimized Auto-watch System =====
  static final List<RxHookWatcher> _watcherStack = [];

  int? _lastHashCode;

  Rx(this._value, {this.debugLabel, Ref? ref}) {
    _lastHashCode = _value.hashCode;
    ref?.onDispose(dispose);
  }

  /// Returns the current value of the `Rx` object.
  ///
  /// If called within an `RxHook`'s builder, it automatically registers
  /// the `RxHook` to rebuild when this `Rx`'s value changes.
  T get value {
    /// dependency tracking
    _notifyCurrentWatcher();
    return _value;
  }

  set value(T newValue) {
    final newHash = newValue.hashCode;
    if (identical(_value, newValue)) return;
    if (_lastHashCode == newHash && _value == newValue) return;

    _value = newValue;
    _lastHashCode = newHash;
    _scheduleBatchNotification();
    // if (_value != newValue) {
    //   _value = newValue;
    //   _notify();
    // }
  }

  /// Subscribes a [listener] to changes in the `Rx`'s value.
  ///
  /// The [listener] will be called whenever the `value` of this `Rx` changes.
  /// It will *not* be called immediately with the current value.
  RxSubscription<T> subscribe(RxEvent<T> listener) {
    _listeners.add(listener);
    listener(_value);

    final subscription = RxSubscription(event: listener, listeners: _listeners);
    return subscription;
  }

  Stream<T> get stream async* {
    yield value;
    final controller = StreamController<T>();

    final sub = subscribe((val) => controller.add(val));
    await for (final val in controller.stream) {
      yield val;
    }

    sub.cancel();
    await controller.close();
  }

  Rx<R> map<R>(R Function(T value) transform) {
    final result = Rx<R>(transform(value));
    subscribe((val) => result.value = transform(val));
    return result;
  }

  /// Subscribes a [listener] to changes in the `Rx`'s value and
  /// immediately calls the [listener] with the current value.
  ///
  /// The [listener] will be called whenever the `value` of this `Rx` changes,
  /// and also once immediately upon subscription with the current value.
  void listen(RxEvent<T> listener) {
    _listeners.add(listener);
    listener(_value);
  }

  void dispose() {
    _listeners.clear();
  }

  /// Removes a previously subscribed [listener].
  ///
  /// The [listener] will no longer receive updates when the `Rx`'s value changes.
  void removeListener(RxEvent<T> listener) {
    _listeners.remove(listener);
  }

  /// Schedule batched notification to prevent cascade updates
  void _scheduleBatchNotification() {
    _pendingNotifications.add(this);

    if (_batchTimer?.isActive != true) {
      _batchTimer = Timer(_batchDelay, _executeBatchNotifications);
    }
  }

  static void _executeBatchNotifications() {
    if (_pendingNotifications.isEmpty) return;

    // Copy to avoid modification during iteration
    final toNotify = Set<Rx>.from(_pendingNotifications);
    _pendingNotifications.clear();

    for (final rx in toNotify) {
      rx._immediateNotify();
    }
  }

  /// Immediate notification without batching
  void _immediateNotify() {
    if (_listeners.isEmpty) return;

    // Copy listeners to avoid concurrent modification
    final currentListenersWidget = Set<RxEvent<T>>.from(_listeners);
    for (final listenerWidget in currentListenersWidget) {
      try {
        listenerWidget(_value);
      } catch (e) {
        // Remove broken listeners automatically
        _listeners.remove(listenerWidget);
        debugPrint('RxHook: Removed broken listener: $e');
      }
    }
  }

  /// Force immediate notification (bypass batching)
  void notifyNow() {
    _immediateNotify();
  }

  // void _notify() {
  //   for (var listener in _listeners) {
  //     listener(_value);
  //   }
  // }

  void _notifyCurrentWatcher() {
    if (_watcherStack.isNotEmpty) {
      _watcherStack.last.watch(this);
    }
  }

  static void pushWatcher(RxHookWatcher watcher) {
    _watcherStack.add(watcher);
  }

  static void popWatcher() {
    if (_watcherStack.isNotEmpty) {
      _watcherStack.removeLast();
    }
  }

  @override
  String toString() => 'Rx($value)';
}

extension RxExtension<T> on T {
  Rx<T> get rx => Rx<T>(this, ref: RxContext.currentRef, debugLabel: '$runtimeType');
  Rx<T?> get rxNullable => Rx<T?>(this, ref: RxContext.currentRef, debugLabel: '$runtimeType');
}