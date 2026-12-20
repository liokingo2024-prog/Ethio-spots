part of 'directory.dart';

// Addis Ababa uses UTC+3 year-round. Use the same clock for search and details.
DateTime addisTime() => DateTime.now().toUtc().add(const Duration(hours: 3));

bool openNow(Spot spot, {DateTime? at}) {
  final time = at ?? addisTime();
  final minutes = time.hour * 60 + time.minute;
  bool covers(int day, {required bool yesterday}) {
    if (day >= spot.hours.length) return false;
    final match = RegExp(
      r'^(\d\d?):(\d\d)[–-](\d\d?):(\d\d)$',
    ).firstMatch(spot.hours[day]);
    if (match == null) return false;
    final start = int.parse(match[1]!) * 60 + int.parse(match[2]!);
    final end = int.parse(match[3]!) * 60 + int.parse(match[4]!);
    if (yesterday) return end < start && minutes < end;
    return minutes >= start && (minutes < end || end < start);
  }

  return covers(time.weekday - 1, yesterday: false) ||
      covers((time.weekday + 5) % 7, yesterday: true);
}

String _normalize(String text) => text
    .toLowerCase()
    .replaceAll('é', 'e')
    .replaceAll(RegExp(r'm[ -]?pesa'), 'mpesa')
    .replaceAll(RegExp(r'cbe[ -]?birr'), 'cbebirr')
    .replaceAll(RegExp(r'tele[ -]?birr'), 'telebirr')
    .replaceAll(RegExp(r'[^a-z0-9\u1200-\u137f]+'), ' ')
    .trim();

bool _contains(String text, String term) => ' $text '.contains(' $term ');

const _categories = {
  'Coffee': 'coffee cafe espresso cappuccino latte macchiato bunna buna ቡና ካፌ',
  'Culture': 'culture museum exhibition gallery history ባህል',
  'Nature': 'nature hiking hike trail outdoors ተፈጥሮ',
  'Dining':
      'dining restaurant meals dinner lunch breakfast food injera pizza bakery ምግብ ሬስቶራንት nyaata',
  'Shopping': 'shopping sook souvenirs boutique gifts ሱቅ suuqii',
  'Hotel': 'hotel lodging guesthouse ሆቴል',
  'Pharmacy': 'pharmacy medicine prescriptions ፋርማሲ qoricha',
  'Hardware': 'hardware construction cement tools ኮንስትራክሽን',
};

const _topics = {
  'Coffee': 'coffee cafe roasted beans espresso latte macchiato tea',
  'Culture':
      'culture museums art gallery exhibition history heritage monuments',
  'Nature': 'nature park trails trees mountains hiking outdoor scenic views',
  'Dining': 'restaurant dining meals food lunch dinner traditional cuisine',
  'Shopping':
      'shopping store souvenirs clothing fashion artisan handmade gifts',
  'Hotel': 'hotel inn accommodation stay lodging rooms guests sleep',
  'Pharmacy':
      'pharmacy medicine prescription drugs healthcare medical supplies',
  'Hardware': 'hardware construction tools metal cement building materials',
};

const _questions = {
  'hours': 'business hours schedule opening closing times days weekend',
  'payments': 'payment pay money cash accepted cards banking',
  'location':
      'address location directions street neighborhood situated nearby landmark',
  'contact': 'contact telephone mobile call number messaging reach',
  'reviews': 'customer reviews ratings feedback opinions recommend experiences',
  'about':
      'description specialty products services offers activities highlights',
};

const _ownerQuestions = {
  ..._questions,
  'improve': 'suggestions improve enhance optimize profile listing advice tips',
  'performance':
      'statistics views traffic visits analytics engagement performance',
};

class ShopAI {
  final Directory directory;
  ShopAI(this.directory);

  // Edited listings get a new Spot. Expando releases old vectors with their spot.
  final _vectors = Expando<Float32List>();
  final _topicsCache = <String, Float32List>{};

  String? _nearest(String text, Map<String, String> topics, double threshold) {
    final model = directory.model;
    if (model == null) return null;
    final query = model.encode(text);
    String? best;
    for (final entry in topics.entries) {
      final vector = _topicsCache.putIfAbsent(
        entry.value,
        () => model.encode(entry.value),
      );
      final score = Embeddings.similarity(query, vector);
      if (score > threshold) {
        best = entry.key;
        threshold = score;
      }
    }
    return best;
  }

  String? categoryFor(String input) {
    final text = _normalize(input);
    final words = text.split(' ').toSet();
    final matches = _categories.entries.where(
      (e) => e.value.split(' ').any(words.contains),
    );
    if (matches.length == 1) return matches.first.key;
    return _nearest(text, _topics, .36);
  }

  Spot? mentionedShop(String question) {
    final q = _normalize(question);
    // A longer shop name can contain a shorter one. Do not answer for the
    // shorter listing if the user named a different, hidden business.
    final names = {
      for (final s in directory.spots) s: _normalize(s.name.split(' / ').first),
    };
    final exact = names.keys.where(
      (s) => names[s]!.isNotEmpty && _contains(q, names[s]!),
    );
    if (exact.isNotEmpty) {
      return exact.length == 1 && exact.first.live ? exact.first : null;
    }
    // "Is Tomoca open?" may use just the distinctive part of a name.
    final areas = directory.spots.map((s) => _normalize(s.area)).toSet();
    final matches = names.keys.where((s) {
      final first = names[s]!.split(' ').first;
      return s.live &&
          first.length >= 4 &&
          _contains(q, first) &&
          !areas.contains(first) &&
          !_filler.contains(first) &&
          !_categories.values.any((terms) => _contains(terms, first));
    });
    return matches.length == 1 ? matches.first : null;
  }

  static final _filler =
      ('a an the some can i me my for to in at near nearby where what which is '
              'are please find show want looking recommend good with that take takes '
              'accept accepts pay by and or open now saved best highest top rated '
              'places place spots shops addis ababa')
          .split(' ')
          .toSet();

  /// Apply concrete constraints first, then rank literal and related matches.
  List<Spot> search(
    String input, {
    String category = '',
    int sort = 0,
    DateTime? at,
  }) {
    final query = _normalize(input);
    final live = directory.spots.where((s) => s.live);
    final saved = sort == 2 || _contains(query, 'saved');
    final now = _contains(query, 'open now') || _contains(query, 'open');
    final payments = paymentOptions
        .where((p) => _contains(query, _normalize(p)))
        .toList();
    final areas =
        live
            .map((s) => _normalize(s.area))
            .where(
              (area) =>
                  area.isNotEmpty &&
                  area != 'addis ababa' &&
                  _contains(query, area),
            )
            .toSet()
            .toList()
          ..sort((a, b) => b.length.compareTo(a.length));
    final area = areas.firstOrNull;
    final top =
        sort == 1 ||
        _contains(query, 'best') ||
        _contains(query, 'top rated') ||
        _contains(query, 'highest rated');
    final terms = query
        .split(' ')
        .where(
          (word) =>
              word.isNotEmpty &&
              !_filler.contains(word) &&
              (area == null || !_contains(area, word)) &&
              !payments.any((p) => _normalize(p) == word),
        )
        .toSet();
    if (terms.isEmpty &&
        query.isNotEmpty &&
        area == null &&
        payments.isEmpty &&
        !now &&
        !saved &&
        !top &&
        !const {'places', 'shops', 'spots', 'addis ababa'}.contains(query)) {
      terms.add(query);
    }
    final meaning = terms.join(' ');
    final topic = meaning.isEmpty ? null : categoryFor(meaning);
    final model = directory.model;
    final vector = model != null && meaning.isNotEmpty
        ? model.encode(meaning)
        : null;
    final results = <(Spot, double)>[];
    final time = at ?? addisTime();
    for (final s in live) {
      if (category.isNotEmpty && category != s.category) continue;
      if (saved && !directory.saved.contains(s.id)) continue;
      if (now && !openNow(s, at: time)) continue;
      if (!payments.every(s.payments.contains)) continue;
      final name = _normalize(s.name);
      final address = _normalize('${s.area} ${s.landmark}');
      if (area != null && !_contains(address, area)) continue;
      double score = 0;
      if (query.isNotEmpty) {
        final fields =
            '$name $address ${_normalize(s.category)} ${_normalize(s.about)}';
        if (name.contains(query)) score += 8;
        if (fields.contains(query)) score += 4;
        if (terms.isNotEmpty) {
          final hits = terms.where(fields.contains).length;
          if (hits == terms.length) score += 3;
          if (topic == s.category) score += 2;
          if (vector != null && meaning.length >= 4) {
            final semantic = Embeddings.similarity(
              vector,
              _vectors[s] ??= model!.encode('${s.category} ${s.about}'),
            );
            if (score > 0 || semantic >= .48) score += semantic.clamp(0, 1);
          }
          if (score == 0) continue;
          score += hits / terms.length;
        }
      }
      results.add((s, score));
    }
    if (top || query.isNotEmpty) {
      results.sort((a, b) {
        if (top) {
          final diff = directory.rating(b.$1).compareTo(directory.rating(a.$1));
          if (diff != 0) return diff;
        }
        return b.$2.compareTo(a.$2);
      });
    }
    return results.map((e) => e.$1).toList();
  }

  String answer(Spot s, String question, {bool owner = false, DateTime? at}) {
    final q = _normalize(question);
    final words = q.split(' ').toSet();
    bool mentions(String list) => list.split(' ').any(words.contains);
    final reviews = directory.forSpot(s).toList();
    final day = days.indexWhere((day) => _contains(q, day.toLowerCase()));
    final time = at ?? addisTime();
    final payment = paymentOptions
        .where((p) => _contains(q, _normalize(p)))
        .firstOrNull;
    final intent = switch (q) {
      _ when owner && mentions('views performance stats statistics') =>
        'performance',
      _ when owner && mentions('improve tips improvements missing update') =>
        'improve',
      _
          when payment != null ||
              mentions('pay payments payment accept card cards ክፍያ') =>
        'payments',
      _ when mentions('phone contact number call telegram whatsapp ስልክ') =>
        'contact',
      _ when mentions('rating reviews feedback stars rated review ratings') =>
        'reviews',
      _
          when mentions(
                'address where location directions landmark map located አድራሻ',
              ) ||
              _contains(q, 'get there') =>
        'location',
      _ when mentions('parking delivery wifi prices cost price') => null,
      _
          when day >= 0 ||
              mentions(
                'open opens opening hours closed close closes closing today tomorrow weekend weekends time ሰዓት',
              ) =>
        'hours',
      _
          when mentions('about offer offers services special sell known') ||
              q == _normalize(s.name.split(' / ').first) ||
              q == _normalize(s.name.split(' ').first) ||
              _contains(q, 'tell me more') =>
        'about',
      _ => _nearest(q, owner ? _ownerQuestions : _questions, .45),
    };
    if (intent == 'improve') {
      final pending = reviews.where((r) => r.reply.trim().isEmpty).length;
      final tasks = [
        if (!s.live) 'Check the details and turn on visibility when ready.',
        if (s.image.isEmpty)
          'Add a storefront photo so visitors can recognize the shop.',
        if (s.phone.isEmpty) 'Add a contact number.',
        if (s.payments.isEmpty) 'List the payment methods you accept.',
        if (pending > 0)
          'Reply to $pending unanswered ${pending == 1 ? 'review' : 'reviews'}.',
        if (s.about.length < 60) 'Describe a signature product or service.',
      ];
      return tasks.isEmpty
          ? 'Your listing covers the basics. Check that your hours and location are current.'
          : tasks.join('\n\n');
    }
    if (intent == 'performance') {
      return '${directory.views[s.id] ?? 0} views and ${reviews.length} reviews on this device. ${reviews.where((r) => r.reply.isEmpty).length} awaiting a reply.';
    }
    switch (intent) {
      case 'hours':
        if (s.hours.length < 7) {
          return 'The weekly schedule is incomplete. Check with the shop.';
        }
        if (mentions('weekend weekends')) {
          return 'Saturday: ${s.hours[5]}\nSunday: ${s.hours[6]} (Addis time)';
        }
        final index = day >= 0
            ? day
            : mentions('tomorrow')
            ? time.weekday % 7
            : time.weekday - 1;
        final status = index == time.weekday - 1
            ? (openNow(s, at: time) ? 'Open now. ' : 'Closed now. ')
            : '';
        return '$status${days[index]}: ${s.hours[index]} (Addis time).';
      case 'payments':
        if (s.payments.isEmpty) {
          return 'No payment methods are listed. Check with the shop before visiting.';
        }
        final note = payment != null && !s.payments.contains(payment)
            ? '$payment is unconfirmed. '
            : '';
        return '${note}Listed payment methods: ${s.payments.join(', ')}.';
      case 'contact':
        final details = [
          if (s.phone.isNotEmpty) '+251 ${s.phone}',
          if (s.telegram.isNotEmpty) 'Telegram: t.me/${s.telegram}',
          if (s.whatsapp.isNotEmpty) 'WhatsApp: wa.me/${s.whatsapp}',
        ];
        return details.isEmpty
            ? 'No contact details are listed.'
            : details.join('\n');
      case 'location':
        return s.landmark.isEmpty ? s.address : s.landmark;
      case 'reviews':
        final rating = directory.rating(s);
        final summary = rating > 0
            ? 'Rated ${rating.toStringAsFixed(1)} out of 5. '
            : '';
        if (reviews.isEmpty) return '${summary}No written reviews yet.';
        final quote = reviews.first.note;
        return '$summary${reviews.length} written ${reviews.length == 1 ? 'review' : 'reviews'}.\n\nLatest review: “$quote”';
      case 'about':
        return s.about;
    }
    return 'I couldn’t confirm that from this listing. Ask about hours, payment, location, contact details or reviews.';
  }
}
