import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/features/chat/domain/chat_exchange.dart';

abstract interface class ChatRepository {
  /// Oldest first.
  Future<Result<List<ChatExchange>>> readAll();

  /// Adds them after the saved ones. Only finished or stopped answers.
  Future<Result<void>> add(List<ChatExchange> exchanges);

  Future<Result<void>> clear();
}
