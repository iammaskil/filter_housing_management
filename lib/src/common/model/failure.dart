// ignore_for_file: public_member_api_docs, sort_constructors_first
class Failure {
  String message;
  bool isUnconfirmed;
  bool isRetryable;
  Failure({
    required this.message,
    this.isUnconfirmed = false,
    this.isRetryable = false,
  });
  @override
  String toString() => 'Failure(message: $message)';
}
