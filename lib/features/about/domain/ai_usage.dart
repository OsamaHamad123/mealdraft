import 'package:equatable/equatable.dart';
import 'package:mealdraft/core/error/result.dart';

/// What this device can still ask the AI today.
class AiUsage extends Equatable {
  const new({
    required this.isAiOn,
    required this.photosLeft,
    required this.chatsLeft,
    required this.resetsAt,
  });

  final bool isAiOn;
  final int photosLeft;
  final int chatsLeft;
  final DateTime resetsAt;

  @override
  List<Object> get props => [isAiOn, photosLeft, chatsLeft, resetsAt];
}

abstract interface class UsageRepository {
  /// Null when the app runs without a server.
  Future<Result<AiUsage?>> read();
}
