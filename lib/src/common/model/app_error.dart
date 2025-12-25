class AppError {
  AppError({
    required this.message,
  }) {
    timestamp = DateTime.now().microsecondsSinceEpoch;
  }

  final String message;
  late final int timestamp;

  List<Object?> get props => [message, timestamp];

  @override
  String toString() => 'AppError(message: $message, timestamp: $timestamp)';

  @override
  bool operator ==(covariant AppError other) {
    if (identical(this, other)) return true;

    return other.message == message && other.timestamp == timestamp;
  }

  @override
  int get hashCode => message.hashCode ^ timestamp.hashCode;
}
