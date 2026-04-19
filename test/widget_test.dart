import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_app/app.dart';

void main() {
  testWidgets('QuizApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const QuizApp());
  });
}
