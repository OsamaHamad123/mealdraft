import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/network/api_client.dart';
import 'package:mealdraft/core/report/answer_reporter.dart';

class RemoteAnswerReporter implements AnswerReporter {
  const new(this._api);

  /// The server refuses longer texts.
  static const maxAnswerLength = 4000;

  final ApiClient _api;

  @override
  bool get isAvailable => true;

  @override
  Future<Result<void>> report({
    required ReportedKind kind,
    required ReportReason reason,
    required String answer,
  }) => _api.postJson('/v1/report', {
    'kind': kind.name,
    'reason': reason.name,
    'answer': answer.length <= maxAnswerLength
        ? answer
        : answer.substring(0, maxAnswerLength),
  });
}

class NoAnswerReporter implements AnswerReporter {
  const new();

  @override
  bool get isAvailable => false;

  @override
  Future<Result<void>> report({
    required ReportedKind kind,
    required ReportReason reason,
    required String answer,
  }) async => const Err(ServiceDown());
}
