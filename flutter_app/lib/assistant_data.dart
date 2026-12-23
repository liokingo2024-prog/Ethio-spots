part of 'directory.dart';

class AskShop {
  AskShop(this.shop, this.message);
  final Spot shop;
  String message;
}

/// Opens the shop's Telegram chat with the question already typed in.
Uri? telegramMessageUri(Spot shop, String message) {
  if (shop.telegram.isEmpty) return null;
  return Uri.https('t.me', shop.telegram, {'text': message});
}

/// Opens WhatsApp with the question already typed in.
Uri? whatsAppMessageUri(Spot shop, String message) {
  final digits = shop.whatsapp.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  return Uri.https('wa.me', digits, {'text': message});
}

class ChatTurn {
  ChatTurn(
    this.question,
    this.answer,
    this.matches, {
    this.proposal,
    this.ask,
    this.directions = const {},
    this.needsPin = false,
    this.distances = const {},
    this.activity = const [],
    this.applied = false,
  });
  final List<ToolActivity> activity;
  final ChatProposal? proposal;
  final AskShop? ask;
  final Map<Spot, Spot?> directions;
  final bool needsPin;
  final Map<String, double> distances;
  final String question, answer;
  final List<Spot> matches;
  bool applied;

  Map<String, Object> toJson() => {
    'question': question,
    'answer': answer,
    'shopIds': [for (final s in matches) s.id],
  };

  Map<String, Object?> toStorageJson() => {
    'question': question,
    'answer': answer,
    'matches': [for (final s in matches) s.id],
    if (distances.isNotEmpty) 'distances': distances,
    if (directions.isNotEmpty)
      'directions': {
        for (final entry in directions.entries) entry.key.id: entry.value?.id,
      },
    if (needsPin) 'needsPin': true,
    if (activity.isNotEmpty)
      'activity': [for (final step in activity) step.toJson()],
    if (applied) 'applied': true,
    if (proposal case final p?) 'proposal': _proposalJson(p),
    if (ask case final a?) 'ask': _askJson(a),
  };

  static ChatTurn? fromStorage(Map<String, dynamic> json, Directory d) {
    final question = json['question'];
    final answer = json['answer'];
    if (question is! String || answer is! String) return null;
    Spot? spot(Object? id) =>
        id is String ? d.spots.where((s) => s.id == id).firstOrNull : null;

    final matches = <Spot>[];
    final savedMatches = json['matches'];
    if (savedMatches is List) {
      for (final id in savedMatches) {
        final s = spot(id);
        if (s != null && !matches.contains(s)) matches.add(s);
      }
    }

    final distances = <String, double>{};
    final savedDistances = json['distances'];
    if (savedDistances is Map) {
      for (final entry in savedDistances.entries) {
        final value = entry.value;
        if (entry.key is String && value is num && value.isFinite) {
          distances[entry.key as String] = value.toDouble();
        }
      }
    }

    final directions = <Spot, Spot?>{};
    final savedDirections = json['directions'];
    if (savedDirections is Map) {
      for (final entry in savedDirections.entries) {
        final destination = spot(entry.key);
        if (destination == null) continue;
        if (entry.value == null) {
          directions[destination] = null;
        } else {
          final from = spot(entry.value);
          if (from != null) directions[destination] = from;
        }
      }
    }

    final activity = <ToolActivity>[];
    final savedActivity = json['activity'];
    if (savedActivity is List) {
      for (final step in savedActivity) {
        if (step case {'name': String name}) {
          activity.add(
            ToolActivity._(
              name,
              step['count'] is int ? step['count'] as int : null,
              step['failed'] == true,
              step['needsPin'] == true,
            ),
          );
        }
      }
    }

    return ChatTurn(
      question,
      answer,
      matches,
      proposal: _restoreProposal(json['proposal'], d),
      ask: _restoreAsk(json['ask'], d),
      directions: Map.unmodifiable(directions),
      needsPin: json['needsPin'] == true,
      distances: Map.unmodifiable(distances),
      activity: List.unmodifiable(activity),
      applied: json['applied'] == true,
    );
  }
}

Map<String, Object?> _askJson(AskShop ask) => {
  'shop': ask.shop.id,
  'message': ask.message,
};

AskShop? _restoreAsk(Object? saved, Directory d) {
  if (saved is! Map) return null;
  final text = saved['message'];
  if (text is! String || text.trim().isEmpty) return null;
  final shop = d.spots
      .where((s) => s.id == saved['shop'] && s.live && s.hasContact)
      .firstOrNull;
  return shop == null ? null : AskShop(shop, text);
}

Map<String, Object?> _proposalJson(ChatProposal proposal) =>
    switch (proposal) {
      ShopProposal(:final original, :final fields) => {
        'type': 'shop',
        if (original != null) 'original': original.id,
        'fields': fields.toStorageJson(),
      },
      ReplyProposal(:final shop, :final review, :final text, :final previous) => {
        'type': 'reply',
        'shop': shop.id,
        'review': review.id.isNotEmpty
            ? review.id
            : <String, Object>{
                'author': review.author,
                'note': review.note,
                'rating': review.rating,
                'at': review.at,
              },
        'text': text,
        'previous': previous,
      },
    };

ChatProposal? _restoreProposal(Object? saved, Directory d) {
  if (saved is! Map) return null;
  final type = saved['type'];
  if (type == 'shop') {
    final rawFields = saved['fields'];
    if (rawFields is! Map) return null;
    final originalId = saved['original'];
    Spot? original;
    if (originalId != null) {
      original = d.spots
          .where((s) => s.id == originalId && s.owned)
          .firstOrNull;
      if (original == null) return null;
    }
    return ShopProposal(
      original,
      ListingDraft.fromStorage(Map<String, dynamic>.from(rawFields)),
    );
  }
  if (type == 'reply') {
    final shop = d.spots
        .where((s) => s.id == saved['shop'] && s.owned)
        .firstOrNull;
    if (shop == null) return null;
    final savedReview = saved['review'];
    Review? review;
    if (savedReview is String) {
      review = d.forSpot(shop).where((r) => r.id == savedReview).firstOrNull;
    } else if (savedReview is Map) {
      review = d
          .forSpot(shop)
          .where(
            (r) =>
                r.id.isEmpty &&
                r.author == savedReview['author'] &&
                r.note == savedReview['note'] &&
                r.rating == savedReview['rating'] &&
                r.at == savedReview['at'],
          )
          .firstOrNull;
    }
    final text = saved['text'];
    final previous = saved['previous'];
    if (review == null || text is! String || previous is! String) return null;
    final reply = ReplyProposal(shop, review, text, previous: previous);
    return reply.isCurrent(d) ? reply : null;
  }
  return null;
}

/// Builds a fresh, read-only view for each request. Never serialize Directory,
/// Spot or Review wholesale since those records include private fields and images.
class DirectoryAssistant {
  DirectoryAssistant(this.d);
  final Directory d;

  Map<String, Object> _review(
    int i,
    Review r,
    AiTask task, {
    int limit = 240,
  }) => {
    'reviewId': 'r${i + 1}',
    'stars': r.rating,
    'text': _clip(r.note, limit),
    if (task == AiTask.owner) 'replied': r.reply.trim().isNotEmpty,
  };

  Map<String, Object> _listing(Spot s, DateTime now, AiTask task) {
    final reviews = d.forSpot(s).toList();
    return {
      'id': s.id,
      'name': s.name,
      'category': s.category,
      ...s.listingFields,
      'area': s.area,
      'landmark': s.landmark,
      'description': _clip(s.about, 750),
      'payments': s.payments,
      'hasContact': s.hasContact,
      if (!s.isService) 'openNow': openNow(s, at: now),
      if (!s.isService && s.hours.length == days.length)
        'hours': Map.fromIterables(days, s.hours),
      if (d.rating(s) > 0)
        'rating': double.parse(d.rating(s).toStringAsFixed(1)),
      'reviewCount': reviews.length,
      'reviews': [
        for (final (i, r) in reviews.indexed.take(
          task == AiTask.explore ? 2 : 8,
        ))
          _review(i, r, task),
      ],
      if (task == AiTask.shop && s.phone.isNotEmpty) 'phone': '+251${s.phone}',
      if (task == AiTask.owner) ...{
        'visible': s.live,
        if (d.online) ...{
          'views': d.views[s.id] ?? 0,
          'bookmarks': d.saves[s.id] ?? 0,
        } else
          'viewsOnDevice': d.views[s.id] ?? 0,
        'unansweredReviews': reviews
            .where((r) => r.reply.trim().isEmpty)
            .length,
        'hasPhoto': s.image.isNotEmpty,
        'hasPhone': s.phone.isNotEmpty,
      },
    };
  }

  String _clip(String text, int limit) =>
      text.length > limit ? '${text.substring(0, limit)}…' : text;

  Future<ChatTurn> chat(
    String question, {
    Spot? shop,
    MapPoint? origin,
    bool owner = false,
    List<ChatTurn> history = const [],
    void Function(ToolActivity)? onActivity,
  }) async {
    final task = owner
        ? AiTask.owner
        : shop != null
        ? AiTask.shop
        : AiTask.explore;
    // Only public discovery has a local fallback. Owner actions require an API.
    ChatTurn localMatches() {
      final matches = d.ai.search(question).take(5).toList();
      final nearby = RegExp(
        r'near me|nearby',
        caseSensitive: false,
      ).hasMatch(question);
      final answer = matches.isEmpty
          ? d.tr(
              'No matches. Try another service or area.',
              'ሌላ አገልግሎት ወይም አካባቢ ይሞክሩ።',
              'Tajaajila ykn naannoo biraa yaali.',
            )
          : nearby
          ? d.tr(
              'Check the listed areas or include your area in the search. Distance is unknown.',
              'የተዘረዘሩትን አካባቢዎች ይመልከቱ። ርቀቱ አይታወቅም።',
              'Naannolee tarreeffaman ilaali. Fageenyi hin beekamu.',
            )
          : d.tr(
              d.online ? 'Directory matches' : 'Matches from this device',
              'በዚህ መሣሪያ የተገኙ',
              'Bu’aa meeshaa kanaa',
            );
      return ChatTurn(question, answer, matches);
    }

    if (task == AiTask.explore && !d.api.available) return localMatches();
    final now = addisTime();
    final recent = history.reversed.take(6).toList().reversed;
    final List<Spot> shops;
    if (owner && shop == null && d.shops.isEmpty) {
      shops = [];
    } else if (task != AiTask.explore) {
      if (shop == null ||
          !d.spots.contains(shop) ||
          (owner ? !shop.owned : !shop.live)) {
        throw const AiError('This shop is no longer available.');
      }
      shops = [shop];
    } else {
      final live = d.spots.where((s) => s.live).toList();
      // Keep the prompt bounded in larger directories. Include the most recent
      // recommendations for follow-ups, then rank candidates using local search.
      shops = <Spot>{
        if (history.isNotEmpty) ...history.last.matches.where(live.contains),
        ...d.ai.search(question, at: now, allowSaved: false),
        ...live,
      }.take(40).toList();
    }

    final tools = _ShopTools(
      this,
      task,
      shop,
      question,
      origin,
      now,
      onActivity,
    );
    final Map<String, dynamic> result;
    try {
      result = await d.api.request(task, {
        if (task == AiTask.explore) 'hasStartingPoint': origin != null,
        'language': languages[d.language],
        'addisTime': '${now.toIso8601String().split('.').first}+03:00',
        'question': question,
        'history': [for (final turn in recent) turn.toJson()],
        'shops': [for (final s in shops) _listing(s, now, task)],
      }, tools: tools);
    } on AiError catch (error) {
      if (task == AiTask.explore && error == AiError.unavailable) {
        final local = localMatches();
        return ChatTurn(
          question,
          'AI is unavailable. Showing directory results. ${local.answer}',
          local.matches,
        );
      }
      rethrow;
    }
    final answer = result['answer'];
    final ids = result['shopIds'] ?? const [];
    if (answer is! String || answer.trim().isEmpty || ids is! List) {
      throw AiError.invalid;
    }
    final allowed = {
      for (final s in {...shops, ...tools.found})
        if (task == AiTask.explore && s.live && d.spots.contains(s)) s.id: s,
    };
    final matches = ids
        .whereType<String>()
        .toSet()
        .map((id) => allowed[id])
        .whereType<Spot>()
        .take(5)
        .toList();
    return ChatTurn(
      question,
      answer.trim(),
      matches,
      proposal: tools.proposal,
      ask: tools.ask,
      needsPin: tools.needsPin,
      directions: Map.unmodifiable(tools.directions),
      distances: tools.distances,
      activity: List.unmodifiable(tools.activity),
    );
  }
}
