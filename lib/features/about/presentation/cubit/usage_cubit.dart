import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/about/domain/ai_usage.dart';

sealed class UsageState extends Equatable {
  const new();

  @override
  List<Object> get props => [];
}

final class UsageLoading extends UsageState {
  const new();
}

final class UsageKnown extends UsageState {
  const new(this.usage);

  final AiUsage usage;

  @override
  List<Object> get props => [usage];
}

/// This copy of the app has only sample answers.
final class UsageWithoutServer extends UsageState {
  const new();
}

final class UsageFailed extends UsageState {
  const new();
}

class UsageCubit extends Cubit<UsageState> {
  new(this._usage) : super(const UsageLoading());

  final UsageRepository _usage;

  /// Numbers already on the screen stay there until the new ones arrive.
  Future<void> load() async {
    final result = await _usage.read();
    if (isClosed) return;
    emit(switch (result) {
      Ok(value: final usage?) => UsageKnown(usage),
      Ok() => const UsageWithoutServer(),
      Err() => const UsageFailed(),
    });
  }

  Future<void> retry() {
    emit(const UsageLoading());
    return load();
  }
}
