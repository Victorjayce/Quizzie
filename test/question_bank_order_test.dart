import 'package:flutter_test/flutter_test.dart';
import 'package:quizzie/data/models/question.dart';
import 'package:quizzie/screens/question_bank_screen.dart';

void main() {
  test('status changes preserve order until the bank is reopened', () {
    QuestionModel question(String id, String status, int day) => QuestionModel(
      id: id,
      authorId: 'author',
      text: id,
      options: const ['A', 'B'],
      correctIndex: 0,
      status: status,
      createdAt: DateTime(2026, 1, day),
    );
    final a = question('a', 'active', 2);
    final b = question('b', 'inactive', 3);
    final order = QuestionBankOrder();
    expect(order.apply([b, a]).map((q) => q.id), ['a', 'b']);
    final changed = [
      b.copyWith(status: 'active'),
      a.copyWith(status: 'inactive'),
    ];
    expect(order.apply(changed).map((q) => q.id), ['a', 'b']);
    expect(QuestionBankOrder().apply(changed).map((q) => q.id), ['b', 'a']);
  });
}
