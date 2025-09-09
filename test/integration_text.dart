// test/integration_text.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rx_riverpod/core/rx_riverpod/rx.dart';
import 'package:rx_riverpod/core/rx_riverpod/rx_context.dart';
import 'package:rx_riverpod/core/rx_riverpod/rx_hook.dart';

/// ========== Controller ==========
final exampleProvider = NotifierProvider.autoDispose<ExampleController, int>(
  ExampleController.new,
);

class ExampleController extends Notifier<int> {
  late final Rx<String> name;

  @override
  int build() {
    // ❗ Wrap rx creation in RxContext.withRef so ref auto-disposes Rx
    return RxContext.withRef(ref, () {
      name = "initial".rx;
      return 0;
    });
  }

  void increment() => state++;
}

/// ========== UI ==========
class ExampleScreen extends ConsumerWidget {
  const ExampleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counter = ref.watch(exampleProvider);
    final controller = ref.read(exampleProvider.notifier);

    return Column(
      children: [
        Text("Counter: $counter"),
        RxHook((ref) {
          final name = controller.name.value;
          return Text("Name: $name");
        }),
        ElevatedButton(
          onPressed: () {
            controller.name.value = "updated";
          },
          child: const Text("Change Name"),
        ),
      ],
    );
  }
}

/// ========== Integration Test ==========
void main() {
  testWidgets('Rx + Riverpod + UI integration test', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: ExampleScreen()),
        ),
      ),
    );

    // ✅ Check initial values
    expect(find.text("Counter: 0"), findsOneWidget);
    expect(find.text("Name: initial"), findsOneWidget);

    // 🔁 Tap button to update Rx value
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle(); // ✅ wait for UI to rebuild (important)

    // ✅ Expect updated value
    expect(find.text("Name: updated"), findsOneWidget);
  });
}
