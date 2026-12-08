/// Ошибка уровня приложения с сообщением для пользователя.
class AppFailure implements Exception {
  const AppFailure(this.message);

  final String message;

  @override
  String toString() => 'AppFailure: $message';
}
