const taskEvery = 5;

const Map<String, String> tasksLabel = {
  'en': 'Tasks',
  'ru': 'Задания',
};

const Map<String, String> tasksHint = {
  'en': 'Every fifth word comes with a task',
  'ru': 'Каждое пятое слово с заданием',
};

const Map<String, List<String>> taskTexts = {
  'en': [
    'No words, gestures only',
    'Explain while chewing something',
    'Sounds only',
    'Explain while exercising',
    'Explain sadly',
    'Explain cheerfully',
    'Your team wears headphones and reads your lips',
  ],
  'ru': [
    'Без слов, только жестами',
    'Объясни, жуя что-нибудь',
    'Только звуками',
    'Объясни, делая упражнения',
    'Объясни грустно',
    'Объясни весело',
    'Команда в наушниках и читает по губам',
  ],
};

bool hasTask(int wordNumber) => wordNumber % taskEvery == 0;

String? taskFor(int wordNumber, List<String> tasks) {
  if (!hasTask(wordNumber)) return null;
  return tasks[wordNumber ~/ taskEvery % tasks.length];
}
