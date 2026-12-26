part of 'directory.dart';

// Addis Ababa uses UTC+3 year-round. Use the same clock for search and details.
DateTime addisTime() => DateTime.now().toUtc().add(const Duration(hours: 3));

bool openNow(Spot spot, {DateTime? at}) {
  if (spot.isService) return spot.isEmergency;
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
    .replaceAll(RegExp(r'\bplumbers?\b'), 'plumbing')
    .replaceAll(RegExp(r'\belectricians?\b'), 'electrical')
    .replaceAll(RegExp(r'\bmechanics\b'), 'mechanic')
    .replaceAll(RegExp(r'\brepairs\b'), 'repair')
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
      'dining restaurant meals dinner lunch breakfast food injera pizza ምግብ ሬስቶራንት nyaata',
  'Shopping': 'shopping sook souvenirs boutique gifts ሱቅ suuqii',
  'Hotel': 'hotel lodging guesthouse ሆቴል',
  'Pharmacy': 'pharmacy medicine prescriptions ፋርማሲ qoricha',
  'Hardware': 'hardware construction cement tools ኮንስትራክሽን',
  'Bakery': 'bakery bread cakes cake pastry croissant',
  'Bar': 'bar drinks beer wine cocktail pub',
  'Nightclub': 'nightclub dj dance lounge',
  'Juice Bar': 'juice smoothie smoothies shake',
  'Street Food': 'streetfood sambusa samosa firfir kocho',
  'Fast Food': 'fastfood burger chips fries shawarma',
  'Supermarket': 'supermarket mall hypermarket',
  'Grocery': 'grocery groceries vegetables fruit fruits kiosk minimarket',
  'Butcher': 'butcher meat beef lamb slaughter',
  'Clothing': 'clothing clothes fashion dress shirts trousers',
  'Electronics': 'electronics tv television laptop computer fridge appliances',
  'Phone & Accessories': 'phone smartphones mobile sim charger accessories',
  'Furniture': 'furniture sofa bed table chairs cabinet',
  'Books & Stationery': 'books book stationery pens paper notebooks',
  'Cosmetics': 'cosmetics makeup perfume lipstick skincare',
  'Jewelry': 'jewelry jewellery gold silver rings necklace',
  'Gift Shop': 'gift presents',
  'Sports & Fitness': 'sports gym fitness workout exercise football ball',
  'Salon & Barber': 'salon barber haircut hairdresser shave braids',
  'Spa & Massage': 'spa massage sauna',
  'Clinic': 'clinic doctor nurse checkup consultation',
  'Hospital': 'hospital emergency surgery ward inpatient',
  'Veterinary': 'veterinary vet animal livestock',
  'Bank': 'bank branch account loan savings deposit',
  'ATM': 'atm withdraw withdrawal',
  'Money Transfer': 'transfer remittance moneygram exchange forex',
  'Fuel Station': 'fuel petrol diesel gas benzine',
  'Car Wash': 'carwash detailing',
  'Auto Parts': 'autoparts spareparts tires battery engine',
  'Parking': 'parking',
  'Guesthouse': 'guesthouse pension rooms',
  'Tour Operator': 'tour tours tourguide excursion',
  'Travel Agency': 'travel agency flight flights ticket tickets visa',
  'Library': 'library reading study',
  'Cinema': 'cinema movie movies film theater theatre',
  'Event Venue': 'venue hall conference meetings',
  'Coworking': 'coworking desk workspace shared',
  'Internet Cafe': 'internet browsing',
  'Swimming Pool': 'swimming swim pool',
  'School': 'school academy students classes education',
  'Kindergarten': 'kindergarten daycare preschool nursery',
  'Training Center': 'training vocational course courses institute',
  'Church': 'church worship prayer',
  'Mosque': 'mosque masjid',
  'Wedding & Events': 'wedding events planner decor',
  'Photography': 'photography photo studio photographer camera',
  'Printing': 'printing print photocopy photocopies scan banner',
  'Laundry': 'laundry dryclean ironing',
  'Tailor': 'tailor tailoring sewing alteration',
  'Real Estate': 'realestate property rent sale house apartment broker',
  'Construction': 'contractor building renovate masonry',
  'Legal Services': 'legal lawyer attorney notary court',
  'Accounting': 'accounting accountant audit tax bookkeeping',
  'Insurance': 'insurance insure policy',
  'Post Office': 'post postal mail parcel',
  'Courier': 'courier delivery shipping',
  'Agriculture': 'agriculture farm farming seeds fertilizer',
  'Toy Store': 'toys toy kids games',
  'Music & Instruments': 'music instruments guitar krar masinqo piano',
  'Art Gallery': 'art gallery painting paintings sculpture',
  'Handcrafts': 'handcraft handicraft crafts pottery weaving basket',
  'Spices & Honey': 'spices spice honey berbere tej',
  'Government': 'government municipality municipal ministries ministry mayor cityhall council',
  'Park': 'park parks',
  'Transport':
      'transport airport flight flights airline terminal arrivals departures train tram rail lightrail light rail station metro bus taxi',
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

  static final _filler =
      ('a an the some can i me my for to in at near nearby where what which is '
              'are please find show want looking recommend good with that take takes '
              'accept accepts pay by and or open now saved best highest top rated '
              'places place spots shops addis ababa need provider providers')
          .split(' ')
          .toSet();

  /// Apply concrete constraints first, then rank literal and related matches.
  List<Spot> search(
    String input, {
    String category = '',
    int sort = 0,
    bool allowSaved = true,
    DateTime? at,
  }) {
    final query = _normalize(input);
    const serviceTerms = {'service', 'services', 'አገልግሎቶች', 'tajaajiloota'};
    final words = query.split(' ');
    final servicesOnly =
        category == 'Services' || words.any(serviceTerms.contains);
    final live = directory.spots.where((s) => s.live);
    final saved = allowSaved && (sort == 2 || _contains(query, 'saved'));
    final now = _contains(query, 'open now') || _contains(query, 'open');
    final payments = paymentOptions
        .where((p) => _contains(query, _normalize(p)))
        .toList();
    final areas =
        live
            .expand((s) => [s.area, ...s.serviceAreas])
            .map(_normalize)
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
    final terms = words
        .where(
          (word) =>
              word.isNotEmpty &&
              !_filler.contains(word) &&
              !serviceTerms.contains(word) &&
              (area == null || !_contains(area, word)) &&
              !payments.any((p) => _normalize(p) == word),
        )
        .toSet();
    if (terms.isEmpty &&
        query.isNotEmpty &&
        !servicesOnly &&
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
      if (servicesOnly && !s.isService) continue;
      if (category.isNotEmpty &&
          category != 'Services' &&
          category != s.category) {
        continue;
      }
      if (saved && !directory.saved.contains(s.id)) continue;
      if (now && !openNow(s, at: time)) continue;
      if (!payments.every(s.payments.contains)) continue;
      final name = _normalize(s.name);
      final address = _normalize(
        [s.area, s.landmark, ...s.serviceAreas].join(' '),
      );
      if (area != null && !_contains(address, area)) continue;
      double score = 0;
      if (query.isNotEmpty) {
        final fields = _normalize(
          [
            s.name,
            address,
            s.category,
            s.about,
            if (s.isService) 'service services',
            if (s.isService && s.serviceMode != 'on_site')
              'mobile comes to you',
            if (s.isEmergency) 'emergency on call 24/7',
            for (final item in s.menu) item.name,
          ].join(' '),
        );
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
}
