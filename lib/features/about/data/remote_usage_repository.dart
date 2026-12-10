import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/network/api_client.dart';
import 'package:mealdraft/features/about/domain/ai_usage.dart';

class RemoteUsageRepository implements UsageRepository {
  const new(this._api);

  final ApiClient _api;

  @override
  Future<Result<AiUsage?>> read() async =>
      switch (await _api.getJson('/v1/status')) {
        Ok(
          value: {
            'ai': final bool ai,
            'photosLeft': final int photos,
            'chatsLeft': final int chats,
            'resetsAt': final String time,
          },
        ) =>
          Ok(
            AiUsage(
              isAiOn: ai,
              photosLeft: photos,
              chatsLeft: chats,
              resetsAt: DateTime.parse(time),
            ),
          ),
        Ok() => const Err(Unexpected()),
        Err(:final failure) => Err(failure),
      };
}

class NoServerUsage implements UsageRepository {
  const new();

  @override
  Future<Result<AiUsage?>> read() async => const Ok(null);
}
