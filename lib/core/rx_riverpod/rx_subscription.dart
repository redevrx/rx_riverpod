typedef RxEvent<T> = void Function(T it);

class RxSubscription<T> {
  final RxEvent<T> event;
  final Set<RxEvent<T>> _listeners;


  RxSubscription({required this.event, required Set<RxEvent<T>> listeners})
      : _listeners = listeners;

  void cancel() {
    _listeners.remove(event);
  }
}