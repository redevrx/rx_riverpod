import 'package:flutter_test/flutter_test.dart';
import 'package:rx_riverpod/rx_riverpod.dart';

void main() {
  test('Rx should notify listener when value changes', () {
    final rx = 0.rx;
    int? received;

    final sub = rx.subscribe((val) {
      received = val;
    });

    rx.value = 5;
    rx.notifyNow();

    expect(received, 5);

    sub.cancel();
  });

  test('Rx should not notify after dispose', () {
    final rx = 0.rx;
    int callCount = 0;

    final sub = rx.subscribe((val) {
      callCount++;
    });

    rx.value = 1;
    rx.dispose(); // <--- important
    rx.value = 2;
    rx.notifyNow();

    expect(callCount, 1); // only the first notify
    sub.cancel();
  });

  test('Rx .map should track and update value', () {
    final rx = 2.rx;
    final mapped = rx.map((v) => v * 10);
    rx.notifyNow();

    expect(mapped.value, 20);

    rx.value = 3;
    rx.notifyNow();
    expect(mapped.value, 30);
  });
}
