part of 'directory.dart';

sealed class ChatProposal {}

class ShopProposal extends ChatProposal {
  ShopProposal(this.original, this.fields);
  final Spot? original;
  final ListingDraft fields;
}

class ReplyProposal extends ChatProposal {
  ReplyProposal(this.shop, this.review, this.text, {String? previous})
    : previous = previous ?? review.reply;
  final Spot shop;
  final Review review;
  final String text, previous;

  bool isCurrent(Directory d) =>
      shop.owned &&
      d.spots.contains(shop) &&
      d.forSpot(shop).contains(review) &&
      review.reply == previous;
}

const _string = {'type': 'string'};
const _strings = {'type': 'array', 'items': _string};
const _id = {'shopId': _string};
const _fields = {
  'name': _string,
  'description': _string,
  'area': _string,
  'phone': _string,
  'category': {'type': 'string', 'enum': categories},
  'payments': {
    'type': 'array',
    'items': {'type': 'string', 'enum': paymentOptions},
  },
};

Map<String, Object> _tool(
  String name,
  String description,
  Map<String, Object> properties, [
  List<String> required = const [],
]) => {
  'name': name,
  'description': description,
  'parameters': {
    'type': 'object',
    'properties': properties,
    if (required.isNotEmpty) 'required': required,
  },
};

class _PinRequired extends AiError {
  const _PinRequired(super.message);
}

/// Only keep local outcome metadata. Never copy provider arguments, shop
/// records or review text into the activity log.
class ToolActivity {
  final String name;
  final int? count;
  final bool failed, needsPin;

  const ToolActivity._(this.name, this.count, this.failed, this.needsPin);

  Map<String, Object> toJson() => {
    'name': name,
    if (count != null) 'count': count!,
    if (failed) 'failed': true,
    if (needsPin) 'needsPin': true,
  };
}

/// A fresh capability set per question. The model can propose changes but
/// never obtains a write operation, a launchable URI or the user's pin.
class _ShopTools implements AiTools {
  _ShopTools(
    this.assistant,
    this.task,
    this.selected,
    this.question,
    this.origin,
    this.now,
    this.onActivity,
  ) : selectedReviews = selected == null
          ? []
          : assistant.d.forSpot(selected).toList();
  final List<Review> selectedReviews;
  final DirectoryAssistant assistant;
  Directory get d => assistant.d;
  final AiTask task;
  final Spot? selected;
  final String question;
  final MapPoint? origin;
  final DateTime now;
  final void Function(ToolActivity)? onActivity;
  final activity = <ToolActivity>[];
  final found = <Spot>{};
  final directions = <Spot, Spot?>{};
  final distances = <String, double>{};
  ChatProposal? proposal;
  AskShop? ask;
  bool needsPin = false;

  @override
  late final definitions = [
    if (task == AiTask.explore) ...[
      _tool(
        'search_shops',
        'Search visible places and providers by name, area served, trade, category, payment or open now. Use for mobile providers without pins.',
        {'query': _string},
        ['query'],
      ),
      _tool(
        'find_nearby_shops',
        'Rank places by straight-line distance from the user-selected pin, or from a named shop via nearShopId. Optional query and radiusKm.',
        {
          'query': _string,
          'nearShopId': _string,
          'radiusKm': {'type': 'number'},
        },
      ),
      _tool(
        'compare_shops',
        'Compare two to four visible places by ID.',
        {'shopIds': _strings},
        ['shopIds'],
      ),
    ],
    if (task == AiTask.explore || selected != null) ...[
      _tool(
        'get_shop_details',
        'Get current details, contact information and hours.',
        _id,
        ['shopId'],
      ),
      _tool(
        'get_shop_reviews',
        'Read up to 10 reviews at a time. Offset starts at zero.',
        {
          ..._id,
          'offset': {'type': 'integer'},
        },
        ['shopId'],
      ),
      _tool(
        'get_directions',
        'Show an in-app directions map and a Google Maps link to shopId. '
            'If available, use fromShopId only when the user names a starting shop.',
        {..._id, if (task == AiTask.explore) 'fromShopId': _string},
        ['shopId'],
      ),
      if (task != AiTask.owner)
        _tool(
          'ask_shop',
          'Draft a short message the user can send to a shop on Telegram, '
              'WhatsApp or by phone. Use when the user wants to ask a shop '
              'about price, availability, stock, hours or anything else. '
              'Nothing is sent for them; the user sends the draft themselves.',
          {..._id, 'message': _string},
          ['shopId', 'message'],
        ),
    ],
    if (task == AiTask.owner) ...[
      _tool(
        'create_shop',
        'Propose a new shop for review. Use only owner-supplied facts.',
        _fields,
        ['name'],
      ),
      if (selected != null) ...[
        _tool(
          'update_shop',
          'Propose only the requested changes to the selected shop. Omit unchanged fields.',
          {..._id, ..._fields},
          ['shopId'],
        ),
        _tool(
          'reply_to_review',
          'Prepare a suggested reply for an existing review. The owner must approve it.',
          {..._id, 'reviewId': _string, 'reply': _string},
          ['shopId', 'reviewId', 'reply'],
        ),
      ],
    ],
  ];

  Spot _shop(Object? id) {
    final s = d.spots.where((s) => s.id == id).firstOrNull;
    if (s == null ||
        (task == AiTask.explore
            ? !s.live
            : s != selected || (task == AiTask.owner ? !s.owned : !s.live))) {
      throw const AiError('Shop unavailable in this conversation.');
    }
    found.add(s);
    return s;
  }

  Map<String, Object> _details(Spot s) => {
    ...assistant._listing(s, now, task),
    if (s.phone.isNotEmpty) 'phone': '+251${s.phone}',
    if (s.telegram.isNotEmpty) 'telegram': s.telegram,
    if (s.whatsapp.isNotEmpty) 'whatsapp': s.whatsapp,
  };

  @override
  Map<String, Object> invoke(String name, Map<String, dynamic> args) {
    final spec = definitions.where((item) => item['name'] == name).firstOrNull;
    if (spec == null) {
      return {'error': 'Tool unavailable in this conversation.'};
    }
    final fields = (spec['parameters'] as Map)['properties'] as Map;
    Map<String, Object> result;
    var pinRequired = false;
    try {
      if (args.keys.any((key) => !fields.containsKey(key))) {
        throw const AiError('Unexpected argument.');
      }
      result = _run(name, args);
    } on AiError catch (e) {
      if (e is _PinRequired) pinRequired = needsPin = true;
      result = {'error': e.message};
    }
    final count = switch (result) {
      {'reviews': List reviews} => reviews.length,
      {'total': int total} => total,
      {'shops': List shops} => shops.length,
      _ => null,
    };
    final step = ToolActivity._(
      name,
      count,
      result.containsKey('error'),
      pinRequired,
    );
    activity.add(step);
    onActivity?.call(step);
    return result;
  }

  Map<String, Object> _run(String name, Map<String, dynamic> args) {
    const invalid = AiError('Invalid tool arguments.');
    switch (name) {
      case 'search_shops':
      case 'find_nearby_shops':
        final query = args['query'] ?? '';
        if (query is! String ||
            query.length > 300 ||
            (name == 'search_shops' && query.trim().isEmpty)) {
          throw invalid;
        }
        final matches = d.ai.search(query, at: now, allowSaved: false);
        final nearby = name == 'find_nearby_shops';
        if (nearby) {
          MapPoint? start = origin;
          if (args['nearShopId'] != null) {
            final anchor = _shop(args['nearShopId']);
            if (!anchor.hasPin) {
              throw const _PinRequired(
                'This place has no pin. Ask the user to choose a starting point.',
              );
            }
            start = MapPoint(anchor.latitude, anchor.longitude);
            matches.remove(anchor);
          }
          if (start == null) {
            throw const _PinRequired(
              'Ask the user to choose a starting point on the map.',
            );
          }
          needsPin = false;
          final radius = args['radiusKm'];
          if (radius != null &&
              (radius is! num || !radius.isFinite || radius <= 0)) {
            throw invalid;
          }
          matches.removeWhere((s) => !s.hasPin);
          for (final s in matches) {
            distances[s.id] = start.distanceKm(s);
          }
          if (radius is num) {
            matches.removeWhere((s) => distances[s.id]! > radius);
          }
          matches.sort((a, b) => distances[a.id]!.compareTo(distances[b.id]!));
        }
        final limited = matches.take(10).toList();
        found.addAll(limited);
        return {
          'total': matches.length,
          'shops': [
            for (final s in limited)
              {
                'id': s.id,
                'name': s.name,
                'area': s.area,
                'category': s.category,
                'rating': d.rating(s).toStringAsFixed(1),
                ...s.listingFields,
                if (!s.isService) 'openNow': openNow(s, at: now),
                'payments': s.payments,
                if (nearby)
                  'distanceKm': double.parse(
                    distances[s.id]!.toStringAsFixed(2),
                  ),
              },
          ],
        };
      case 'get_shop_details':
        return _details(_shop(args['shopId']));
      case 'compare_shops':
        final ids = args['shopIds'];
        if (ids is! List ||
            ids.length < 2 ||
            ids.length > 4 ||
            ids.toSet().length != ids.length) {
          throw invalid;
        }
        return {
          'shops': [for (final id in ids) _details(_shop(id))],
        };
      case 'get_shop_reviews':
        final s = _shop(args['shopId']);
        final offset = args['offset'] ?? 0;
        if (offset is! int || offset < 0) throw invalid;
        final reviews = selected == null
            ? d.forSpot(s).toList()
            : selectedReviews;
        return {
          'total': reviews.length,
          'reviews': [
            for (final (i, r) in reviews.indexed.skip(offset).take(10))
              assistant._review(i, r, task, limit: 700),
          ],
        };
      case 'get_directions':
        final s = _shop(args['shopId']);
        final from = args['fromShopId'] == null
            ? null
            : _shop(args['fromShopId']);
        if (s.mobileOnly || (from?.mobileOnly ?? false)) {
          throw const AiError(
            'Mobile providers travel to the customer and have no public address.',
          );
        }
        directions[s] = from;
        return {
          if (from != null) 'from': from.name,
          'hasDestinationPin': s.hasPin,
          'hasStartPin': from != null ? from.hasPin : origin != null,
          'destination': s.name,
          'address': s.address,
          'status':
              'Directions card ready. The user can open Google Maps. Preview requires both pins.',
        };
      case 'ask_shop':
        if (ask != null) {
          throw const AiError('Draft one shop message at a time.');
        }
        final s = _shop(args['shopId']);
        final text = args['message'];
        if (text is! String || text.trim().isEmpty || text.length > 500) {
          throw invalid;
        }
        if (!s.hasContact) {
          throw const AiError(
            'This place has no Telegram, WhatsApp or phone contact saved.',
          );
        }
        ask = AskShop(s, text.trim());
        return {
          'status':
              'Message drafted. The user must review it and send it themselves.',
          'channels': [
            if (s.telegram.isNotEmpty) 'telegram',
            if (s.whatsapp.isNotEmpty) 'whatsapp',
            if (s.phone.isNotEmpty) 'phone',
          ],
        };
      case 'create_shop':
      case 'update_shop':
        if (proposal != null) {
          throw const AiError('Review one proposal at a time.');
        }
        final original = name == 'update_shop' ? _shop(args['shopId']) : null;
        if (original == null &&
            (args['name'] is! String ||
                (args['name'] as String).trim().isEmpty)) {
          throw invalid;
        }
        final fields = const ListingDraft().withSuggestions(
          args,
          question,
          allowPartial: original != null,
        );
        proposal = ShopProposal(original, fields);
        return {'status': 'Draft ready for user review. No changes saved.'};
      case 'reply_to_review':
        if (proposal != null) {
          throw const AiError('Review one proposal at a time.');
        }
        final s = _shop(args['shopId']);
        final text = args['reply'];
        if (text is! String || text.trim().isEmpty || text.length > 1500) {
          throw invalid;
        }
        final review = selectedReviews.indexed
            .where((pair) => 'r${pair.$1 + 1}' == args['reviewId'])
            .firstOrNull
            ?.$2;
        if (review == null || !d.forSpot(s).contains(review)) throw invalid;
        proposal = ReplyProposal(s, review, text.trim());
        return {'status': 'Draft ready for owner approval. No reply posted.'};
      default:
        throw invalid;
    }
  }
}
