import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storyclip/app.dart';

void main() {
  testWidgets('home shell renders Persian UI', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: StoryClipApp()));
    await tester.pumpAndSettle();

    expect(find.text('از کجا شروع کنیم؟'), findsOneWidget);
    expect(find.text('ساخت استوری'), findsOneWidget);
    expect(find.text('ساخت ریلز'), findsOneWidget);
  });
}
