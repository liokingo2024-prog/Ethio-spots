part of 'directory.dart';

class TalkMessage {
  TalkMessage({
    required this.id,
    required this.senderId,
    required this.body,
    this.at = 0,
  });

  final String id, senderId, body;
  final int at;

  Map<String, dynamic> toStorageJson() => {
    'id': id,
    'sender': senderId,
    'body': body,
    'at': at,
  };

  static TalkMessage? fromStorage(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final body = raw['body'];
    if (id is! String || body is! String || body.trim().isEmpty) return null;
    return TalkMessage(
      id: id,
      senderId: raw['sender'] is String ? raw['sender'] as String : '',
      body: body,
      at: raw['at'] is int ? raw['at'] as int : 0,
    );
  }
}

class Talk {
  Talk({
    required this.id,
    required this.listingId,
    required this.customerId,
    required this.listingName,
    required this.customerName,
    this.createdAt = 0,
    List<TalkMessage> messages = const [],
  }) : messages = [...messages]..sort((a, b) => a.at.compareTo(b.at));

  final String id, listingId, customerId, listingName, customerName;
  final int createdAt;
  final List<TalkMessage> messages;

  int get updatedAt {
    var at = createdAt;
    for (final message in messages) {
      if (message.at > at) at = message.at;
    }
    return at;
  }

  TalkMessage? get lastMessage => messages.isEmpty ? null : messages.last;

  Map<String, dynamic> toStorageJson() => {
    'id': id,
    'listing': listingId,
    'listingName': listingName,
    'customer': customerId,
    'customerName': customerName,
    'createdAt': createdAt,
    'messages': [for (final message in messages) message.toStorageJson()],
  };

  static Talk? fromStorage(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final listing = raw['listing'];
    if (id is! String || listing is! String) return null;
    final messages = <TalkMessage>[];
    final saved = raw['messages'];
    if (saved is List) {
      for (final item in saved) {
        final message = TalkMessage.fromStorage(item);
        if (message != null) messages.add(message);
      }
    }
    messages.sort((a, b) => a.at.compareTo(b.at));
    return Talk(
      id: id,
      listingId: listing,
      customerId: raw['customer'] is String ? raw['customer'] as String : '',
      listingName: raw['listingName'] is String
          ? raw['listingName'] as String
          : '',
      customerName: raw['customerName'] is String
          ? raw['customerName'] as String
          : '',
      createdAt: raw['createdAt'] is int ? raw['createdAt'] as int : 0,
      messages: messages,
    );
  }
}
