import 'package:mealdraft/core/error/result.dart';

enum ReportedKind { photo, chat }

enum ReportReason {
  wrong('The facts or numbers are wrong'),
  harmful('It is harmful or offensive'),
  other('Something else');

  new(this.text);

  final String text;
}

/// Tells us about a bad AI answer. It lives in core because both the photo
/// form and the chat use it.
abstract interface class AnswerReporter {
  /// False when the app runs without a server.
  bool get isAvailable;

  Future<Result<void>> report({
    required ReportedKind kind,
    required ReportReason reason,
    required String answer,
  });
}
