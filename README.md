
# Rx Riverpod

A lightweight reactive state management extension for Flutter + Riverpod, inspired by `Rx` and `Hook` patterns.

---

## ✨ Features

- ✅ Simple `.rx` extension to create reactive variables.
- 🔄 Auto-binding with `RxHook` for seamless widget rebuilds.
- ♻️ Auto-dispose when used inside `NotifierProvider` / `ref`.
- 🔌 Integrates well with `flutter_riverpod`.
- 🧪 Support for unit tests and integration tests.

---

## 🚀 Getting Started

### 1. Add dependency

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^1.0.0
```

---

## 🧠 Usage

### Declare Rx variable in Riverpod Notifier

```dart
final exampleProvider = NotifierProvider.autoDispose<ExampleController, int>(
  ExampleController.new,
);

class ExampleController extends Notifier<int> {
  late final Rx<String> name;

  @override
  int build() {
    return RxContext.withRef(ref, () {
      name = "initial".rx;
      return 0;
    });
  }

  void increment() => state++;
}
```

### Use with `RxHook` in UI

```dart
RxHook((ref) {
  final name = ref.read(exampleProvider.notifier).name.value;
  return Text("Name: $name");
}),
```

---

## ✅ Example Widget

```dart
class ExampleScreen extends ConsumerWidget {
  const ExampleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counter = ref.watch(exampleProvider);

    return Column(
      children: [
        Text("Counter: $counter"),
        RxHook((ref) {
          final name = ref.read(exampleProvider.notifier).name.value;
          return Text("Name: $name");
        }),
        ElevatedButton(
          onPressed: () {
            ref.read(exampleProvider.notifier).name.value = "updated";
          },
          child: const Text("Change Name"),
        ),
      ],
    );
  }
}
```

---

## 🧪 Integration Test Example

```dart
testWidgets('Rx + Riverpod + UI integration test', (tester) async {
  await tester.pumpWidget(
    const ProviderScope(
      child: MaterialApp(
        home: Scaffold(body: ExampleScreen()),
      ),
    ),
  );

  expect(find.text("Counter: 0"), findsOneWidget);
  expect(find.text("Name: initial"), findsOneWidget);

  await tester.tap(find.byType(ElevatedButton));
  await tester.pump();

  expect(find.text("Name: updated"), findsOneWidget);
});
```

---

## 🛠️ File Structure

```
lib/
  rx.dart
  rx_hook.dart
  rx_subscription.dart
  rx_context.dart
test/
  integration_test.dart
  unit_test.dart
```

---

## 📬 Contributions

Feel free to open issues or PRs on GitHub. Feedback is welcome!

---

## License

MIT
# rx_riverpod
