import 'package:flutter_test/flutter_test.dart';
import 'package:tag/game/tasks.dart';

void main() {
  test('every fifth word has a task', () {
    expect(hasTask(5), isTrue);
    expect(hasTask(10), isTrue);
  });

  test('words around the fifth have no task', () {
    expect(hasTask(4), isFalse);
    expect(hasTask(6), isFalse);
  });

  test('taskFor returns null for a word without a task', () {
    expect(taskFor(3, taskTexts['ru']!), isNull);
  });

  test('two task words in a row get different tasks', () {
    final tasks = taskTexts['ru']!;
    expect(taskFor(5, tasks), isNot(taskFor(10, tasks)));
  });

  test('every language has the same number of tasks', () {
    expect(taskTexts['en']!.length, taskTexts['ru']!.length);
  });
}
