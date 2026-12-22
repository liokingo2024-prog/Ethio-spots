part of 'directory.dart';

const _maxSavedChats = 20;
const _maxTurnsPerChat = 50;

class ChatConversation {
  ChatConversation({
    required this.id,
    required this.scope,
    this.shopId,
    List<ChatTurn> turns = const [],
    int? updatedAt,
  }) : turns = [...turns],
       updatedAt = updatedAt ?? DateTime.now().millisecondsSinceEpoch;

  final String id;
  final String scope;
  final String? shopId;
  final List<ChatTurn> turns;
  int updatedAt;

  String get title {
    if (turns.isEmpty) return 'New chat';
    final text = turns.first.question.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text.length > 60 ? '${text.substring(0, 60)}…' : text;
  }
}
