/// Набор иконок привычек: ключ → emoji.
const habitIcons = <String, String>{
  'water': '💧',
  'book': '📖',
  'run': '🏃',
  'gym': '🏋️',
  'meditate': '🧘',
  'sleep': '😴',
  'no_smoke': '🚭',
  'vitamins': '💊',
  'code': '💻',
  'music': '🎵',
  'walk': '🚶',
  'stretch': '🤸',
  'journal': '📝',
  'food': '🥗',
  'sun': '☀️',
  'bed': '🛏️',
  'clean': '🧹',
  'study': '🎓',
  'money': '💰',
  'family': '👨‍👩‍👧',
  'pet': '🐕',
  'garden': '🌱',
  'art': '🎨',
  'language': '🌍',
};

const defaultHabitIcon = 'water';

String emojiForIcon(String key) =>
    habitIcons[key] ?? habitIcons[defaultHabitIcon]!;
