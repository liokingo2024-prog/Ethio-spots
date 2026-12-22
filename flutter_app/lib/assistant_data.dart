part of 'directory.dart';

class ChatTurn {
  const ChatTurn(
    this.question,
    this.answer,
    this.matches, {
    this.proposal,
    this.directions = const {},
    this.needsPin = false,
    this.distances = const {},
    this.activity = const [],
  });
  final List<ToolActivity> activity;
  final ChatProposal? proposal;
  final Map<Spot, Spot?> directions;
  final bool needsPin;
  final Map<String, double> distances;
  final String question, answer;
  final List<Spot> matches;

  Map<String, Object> toJson() => {
    'question': question,
    'answer': answer,
    'shopIds': [for (final s in matches) s.id],
  };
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
      needsPin: tools.needsPin,
      directions: Map.unmodifiable(tools.directions),
      distances: tools.distances,
      activity: List.unmodifiable(tools.activity),
    );
  }

  Future<ListingDraft> draft(String notes, ListingDraft existing) async {
    final response = await d.api.request(AiTask.draft, {
      'notes': notes,
      'language': languages[d.language],
      'existing': {
        if (existing.name.isNotEmpty) 'name': existing.name,
        if (existing.description.isNotEmpty)
          'description': existing.description,
        if (existing.area.isNotEmpty) 'area': existing.area,
        if (existing.category.isNotEmpty) 'category': existing.category,
        if (existing.payments != null) 'payments': existing.payments,
      },
      'categories': categories,
      'paymentOptions': paymentOptions,
    });
    return existing.withSuggestions(response, notes);
  }
}
