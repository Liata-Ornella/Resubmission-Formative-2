/// An error whose [message] is already safe and friendly enough to show
/// directly to the user (for example "Photo is larger than 5 MB").
///
/// Services throw this for problems they detect themselves, so that the UI
/// never has to display raw exception text such as stack traces or HTTP
/// response bodies.
class AppException implements Exception {
  final String message;

  const AppException(this.message);

  @override
  String toString() => message;
}
