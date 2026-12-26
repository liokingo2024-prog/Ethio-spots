import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:supabase_flutter/supabase_flutter.dart'
    show
        PostgresChangeEvent,
        RealtimeChannel,
        SignOutScope,
        SupabaseClient;
import 'package:uuid/uuid.dart';

import 'ai_api.dart';
import 'embeddings.dart';

part 'supabase_store.dart';
part 'shop_ai.dart';
part 'listing_draft.dart';
part 'listing.dart';
part 'assistant_data.dart';
part 'assistant_tools.dart';
part 'chat_history.dart';
part 'talks.dart';

const categories = [
  'Coffee',
  'Culture',
  'Nature',
  'Dining',
  'Shopping',
  'Hotel',
  'Pharmacy',
  'Hardware',
  'Bakery',
  'Bar',
  'Nightclub',
  'Juice Bar',
  'Street Food',
  'Fast Food',
  'Supermarket',
  'Grocery',
  'Butcher',
  'Clothing',
  'Electronics',
  'Phone & Accessories',
  'Furniture',
  'Books & Stationery',
  'Cosmetics',
  'Jewelry',
  'Gift Shop',
  'Sports & Fitness',
  'Salon & Barber',
  'Spa & Massage',
  'Clinic',
  'Hospital',
  'Veterinary',
  'Bank',
  'ATM',
  'Money Transfer',
  'Fuel Station',
  'Car Wash',
  'Auto Parts',
  'Parking',
  'Guesthouse',
  'Tour Operator',
  'Travel Agency',
  'Library',
  'Cinema',
  'Event Venue',
  'Coworking',
  'Internet Cafe',
  'Swimming Pool',
  'School',
  'Kindergarten',
  'Training Center',
  'Church',
  'Mosque',
  'Wedding & Events',
  'Photography',
  'Printing',
  'Laundry',
  'Tailor',
  'Real Estate',
  'Construction',
  'Legal Services',
  'Accounting',
  'Insurance',
  'Post Office',
  'Courier',
  'Agriculture',
  'Toy Store',
  'Music & Instruments',
  'Art Gallery',
  'Handcrafts',
  'Spices & Honey',
  'Government',
  'Park',
];
const days = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const standardHours = [
  '08:00–20:00',
  '08:00–20:00',
  '08:00–20:00',
  '08:00–20:00',
  '08:00–22:00',
  '09:00–22:00',
  'Closed',
];
const languages = ['English', 'አማርኛ', 'Afaan Oromoo'];

// Trilingual day labels used by the owner onboarding weekly scheduler.
const dayLabels = [
  ['Monday', 'ሰኞ', 'Wiixata'],
  ['Tuesday', 'ማክሰኞ', 'Kibxata'],
  ['Wednesday', 'ረቡዕ', 'Roobii'],
  ['Thursday', 'ሐሙስ', 'Kamisa'],
  ['Friday', 'አርብ', 'Jimaata'],
  ['Saturday', 'ቅዳሜ', 'Sanbata'],
  ['Sunday', 'እሁድ', 'Dilbata'],
];

const paymentOptions = ['Telebirr', 'CBE Birr', 'M-Pesa', 'Cash'];

// Business categories from the Kotlin add-business wizard mapped onto the
// directory categories used by Explore.
const kotlinCategories = [
  ['Sook / ሱቅ', 'Shopping'],
  ['Pharmacy / ፋርማሲ', 'Pharmacy'],
  ['Cafe / ካፌ', 'Coffee'],
  ['Hotel / ሆቴል', 'Hotel'],
  ['Hardware / ኮንስትራክሽን', 'Hardware'],
  ['Dining / ምግብ', 'Dining'],
  ['Nature / ተፈጥሮ', 'Nature'],
  ['Culture / ባህል', 'Culture'],
];

const searchSuggestions = [
  'Cafe / ካፌ',
  'Sook / ሱቅ',
  'Pharmacy / ፋርማሲ',
  'Hardware / ኮንስትራክሽን',
  'Hotel / ሆቴል',
];

class MapPoint {
  final double latitude, longitude;
  const MapPoint(this.latitude, this.longitude);

  static const cityCenter = MapPoint(9.0192, 38.7525);

  static MapPoint? validated(Object? latitude, Object? longitude) {
    final lat = double.tryParse('$latitude');
    final lng = double.tryParse('$longitude');
    if (lat == null ||
        lng == null ||
        !lat.isFinite ||
        !lng.isFinite ||
        lat.abs() > 90 ||
        lng.abs() > 180) {
      return null;
    }
    return MapPoint(lat, lng);
  }

  String get label =>
      "${latitude.abs().toStringAsFixed(4)}° ${latitude < 0 ? 'S' : 'N'}, "
      "${longitude.abs().toStringAsFixed(4)}° ${longitude < 0 ? 'W' : 'E'}";

  double distanceKm(Spot shop) {
    const rad = math.pi / 180;
    final dy = (shop.latitude - latitude) * rad;
    final dx = (shop.longitude - longitude) * rad;
    final h =
        math.pow(math.sin(dy / 2), 2) +
        math.cos(latitude * rad) *
            math.cos(shop.latitude * rad) *
            math.pow(math.sin(dx / 2), 2);
    return 12742 * math.asin(math.sqrt(h.clamp(0, 1)));
  }
}

class Spot {
  Spot(
    this.id,
    this.name,
    this.category,
    this.area,
    this.about,
    this.photo, {
    this.stars = 0,
    this.owned = false,
    this.live = true,
    String phone = '',
    this.listingType = 'place',
    this.serviceMode,
    this.serviceAreas = const [],
    this.priceType,
    this.priceMin,
    this.priceMax,
    this.isEmergency = false,
    String? contactPhone,
    this.menu = const [],
    this.telegram = '',
    this.whatsapp = '',
    this.image = '',
    this.hours = standardHours,
    this.payments = const [],
    this.landmark = '',
    double? latitude,
    double? longitude,
    this.ownerName = '',
  }) : phone = listingType == 'service' ? contactPhone ?? phone : phone,
       contactPhone = listingType == 'service'
           ? contactPhone ?? phone
           : contactPhone,
       _pin = MapPoint.validated(latitude, longitude);
  final String listingType;
  final String? serviceMode, priceType, contactPhone;
  final List<String> serviceAreas;
  final num? priceMin, priceMax;
  final bool isEmergency;
  final List<ListingItem> menu;

  bool get isService => listingType == 'service';
  bool get mobileOnly => isService && serviceMode == 'mobile';
  String get locationLabel =>
      mobileOnly && serviceAreas.isNotEmpty ? serviceAreas.join(', ') : area;
  String get priceLabel {
    final min = priceMin;
    if (min == null) return '';
    final value = formatBirr(min);
    return switch (priceType) {
      'starting_from' => 'From $value Birr',
      'range' when priceMax != null => '$value–${formatBirr(priceMax!)} Birr',
      'fixed' => '$value Birr',
      _ => '',
    };
  }

  Map<String, Object> get listingFields => {
    'listingType': listingType,
    if (isService) ...{
      'serviceMode': serviceMode ?? 'on_site',
      'serviceAreas': serviceAreas,
      'isEmergency': isEmergency,
    },
    if (priceType != null) 'priceType': priceType!,
    if (priceMin != null) 'priceMin': priceMin!,
    if (priceMax != null) 'priceMax': priceMax!,
    if (!isService && menu.isNotEmpty)
      'menu': menu.map((item) => item.toJson()).toList(),
  };

  final String id,
      name,
      category,
      area,
      about,
      phone,
      telegram,
      whatsapp,
      image;
  final int photo;
  final double stars;
  final bool owned;
  bool live;
  final List<String> hours;
  final List<String> payments;
  final String landmark;
  MapPoint? _pin;
  MapPoint? get pin => _pin;
  bool get hasPin => _pin != null;
  bool get hasContact =>
      telegram.isNotEmpty || whatsapp.isNotEmpty || phone.isNotEmpty;
  double get latitude => (_pin ?? MapPoint.cityCenter).latitude;
  double get longitude => (_pin ?? MapPoint.cityCenter).longitude;
  final String ownerName;

  String get address => isService
      ? '$locationLabel, Ethiopia'
      : landmark.isEmpty
      ? '$area, Addis Ababa, Ethiopia'
      : '$landmark, $area, Addis Ababa, Ethiopia';

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'area': area,
    'about': about,
    'photo': photo,
    'stars': stars,
    'owned': owned,
    'live': live,
    'phone': phone,
    ...listingFields,
    if (contactPhone != null) 'contactPhone': contactPhone,
    'telegram': telegram,
    'whatsapp': whatsapp,
    'image': image,
    'hours': hours,
    'payments': payments,
    'landmark': landmark,
    'hasPin': hasPin,
    'latitude': pin?.latitude,
    'longitude': pin?.longitude,
    'ownerName': ownerName,
  };
  factory Spot.fromJson(Map<String, dynamic> m, {Spot? sample}) {
    var pin = MapPoint.validated(m['latitude'], m['longitude']);
    if (m['hasPin'] == false) {
      pin = null;
    } else if (m['hasPin'] == null) {
      // Legacy records predate coordinates or use the initial map center as
      // a placeholder. Only restore known pins for matching sample listings.
      if (pin?.latitude == MapPoint.cityCenter.latitude &&
          pin?.longitude == MapPoint.cityCenter.longitude) {
        pin = null;
      }
      if (sample != null &&
          sample.id == m['id'] &&
          sample.name == m['name'] &&
          sample.area == m['area']) {
        pin ??= sample.pin;
      }
    }
    return Spot(
      m['id'],
      m['name'],
      m['category'],
      m['area'],
      m['about'],
      m['photo'],
      stars: (m['stars'] ?? 0).toDouble(),
      owned: m['owned'] ?? false,
      live: m['live'] ?? true,
      phone: m['phone'] ?? '',
      listingType: m['listingType'] ?? 'place',
      serviceMode: m['serviceMode'],
      serviceAreas: List<String>.from(m['serviceAreas'] ?? const []),
      priceType: m['priceType'],
      priceMin: m['priceMin'],
      priceMax: m['priceMax'],
      isEmergency: m['isEmergency'] ?? false,
      contactPhone: m['contactPhone'],
      menu: [
        for (final row in m['menu'] ?? const [])
          ListingItem(row['name'], row['price']),
      ],
      telegram: m['telegram'] ?? '',
      whatsapp: m['whatsapp'] ?? '',
      image: m['image'] ?? '',
      hours: List<String>.from(m['hours'] ?? standardHours),
      payments: List<String>.from(m['payments'] ?? const []),
      landmark: m['landmark'] ?? '',
      latitude: pin?.latitude,
      longitude: pin?.longitude,
      ownerName: m['ownerName'] ?? '',
    );
  }
}

class Review {
  Review(
    this.spot,
    this.author,
    this.rating,
    this.note, {
    this.id = '',
    this.reply = '',
    this.helpful = false,
    this.photo = '',
    this.helpfulCount = 0,
    this.at = 0,
  });
  final String id, spot, author, note;
  final int rating;
  String reply;
  bool helpful;
  String photo;
  int helpfulCount;
  final int at;
  Map<String, dynamic> toJson() => {
    'spot': spot,
    'author': author,
    'rating': rating,
    'note': note,
    'reply': reply,
    'helpful': helpful,
    'photo': photo,
    'helpfulCount': helpfulCount,
    'at': at,
  };
  factory Review.fromJson(Map<String, dynamic> m) => Review(
    m['spot'],
    m['author'],
    m['rating'],
    m['note'],
    reply: m['reply'] ?? '',
    helpful: m['helpful'] ?? false,
    photo: m['photo'] ?? '',
    helpfulCount: m['helpfulCount'] ?? 0,
    at: m['at'] ?? 0,
  );
}

class Directory extends ChangeNotifier {
  final SharedPreferences prefs;
  var spots = [
    Spot(
      'entoto',
      'Entoto Park',
      'Nature',
      'Entoto Hill',
      'Follow shaded eucalyptus trails to panoramic views above Addis Ababa. Bring a light jacket for the cooler air on the ridge.',
      -1,
      stars: 4.9,
      payments: const ['Telebirr', 'Cash'],
      landmark: 'Entoto Hill, Addis Ababa',
      latitude: 9.0815,
      longitude: 38.7645,
      hours: List.filled(7, '08:00–18:00'),
    ),
    Spot(
      'tomoca',
      'Tomoca Coffee',
      'Coffee',
      'Piazza',
      'A pioneer of Ethiopian coffee roasting since 1953. Stop at the counter for a bold macchiato and the aroma of freshly ground beans.',
      0,
      stars: 4.8,
      payments: const ['Telebirr', 'Cash'],
      landmark: 'Piazza, Addis Ababa',
      latitude: 9.0340,
      longitude: 38.7440,
      hours: List.filled(7, '07:00–19:00'),
    ),
    Spot(
      'museum',
      'National Museum',
      'Culture',
      'Arat Kilo',
      'Home to Lucy and a collection spanning millions of years of history, from early fossils to contemporary Ethiopian art.',
      1,
      stars: 4.7,
      landmark: 'Arat Kilo, Addis Ababa',
      latitude: 9.0363,
      longitude: 38.7600,
      hours: List.filled(7, '09:00–17:00'),
    ),
    Spot(
      'habesha',
      'Habesha Excellence',
      'Dining',
      'Bole',
      'Step into a world where ancient traditions meet contemporary luxury. Habesha Excellence offers more than just a meal; it’s a sensory journey through the heart of Ethiopia. Our space resonates with the soul-stirring sounds of the Kirar and Masinqo, performed live nightly. Every dish is a masterpiece of gourmet heritage, prepared with premium spices sourced directly from the Ethiopian highlands.',
      2,
      stars: 4.9,
      phone: '911234567',
      owned: true,
      payments: const ['Telebirr', 'CBE Birr', 'Cash'],
      landmark: 'Bole Sub-city, Street 18, Building A',
      latitude: 9.0125,
      longitude: 38.7597,
      ownerName: 'Shop Owner Account',
    ),
    Spot(
      'souvenirs',
      'Unity Park Souvenirs',
      'Shopping',
      'Arat Kilo',
      'Discover woven baskets and handmade pieces from local artisans.',
      3,
      stars: 4.6,
      owned: true,
      live: false,
      payments: const ['Telebirr', 'Cash'],
      landmark: 'Grand Palace, Arat Kilo',
      ownerName: 'Shop Owner Account',
    ),
    Spot(
      'unity',
      'Unity Park',
      'Culture',
      'Grand Palace',
      'Explore the palace grounds, gardens and exhibits that tell the story of Ethiopia’s past and present.',
      1,
      stars: 4.6,
      payments: const ['Telebirr', 'Cash'],
      landmark: 'Grand Palace, Arat Kilo, Addis Ababa',
      latitude: 9.0175,
      longitude: 38.7626,
    ),
    Spot(
      'abyssinia',
      'Abyssinia Restaurant',
      'Dining',
      'Kazanchis',
      'Gather around a shared platter of seasonal vegetables, slow-cooked lentils and spicy wot.',
      2,
      stars: 4.8,
      phone: '911556677',
      owned: true,
      payments: const ['Telebirr', 'CBE Birr', 'Cash'],
      landmark: 'Kazanchis, near ECA',
      ownerName: 'Shop Owner Account',
    ),
    Spot(
      'lalibela',
      'Lalibela Cafe',
      'Coffee',
      'Bole',
      'Freshly roasted coffee, a traditional jebena service and a quiet place to meet friends.',
      0,
      stars: 4.7,
      phone: '911778899',
      owned: true,
      payments: const ['Telebirr', 'M-Pesa', 'Cash'],
      landmark: 'Bole Road, near Getu Commercial Center',
      ownerName: 'Shop Owner Account',
    ),
    Spot(
      'bolesook',
      'Bole Sook & Pharmacy / ቦሌ ሱቅ',
      'Pharmacy',
      'Bole',
      'Vast selection of essential commodities, baby foods, high-quality prescription pharmaceuticals, and local spices.',
      3,
      stars: 4.6,
      phone: '912345678',
      telegram: 'boledirectory',
      payments: const ['Telebirr', 'CBE Birr', 'Cash'],
      landmark: 'Next to Bole Medhanialem Church',
      latitude: 9.0012,
      longitude: 38.7844,
      ownerName: 'Abebe Kebede',
      hours: const [
        '08:00–22:00',
        '08:00–22:00',
        '08:00–22:00',
        '08:00–22:00',
        '08:00–22:00',
        '08:00–22:00',
        '10:00–18:00',
      ],
    ),
    Spot(
      'hajicafe',
      'Haji Cafe / ሐጂ ካፌ',
      'Coffee',
      'Piazza',
      'Traditional freshly roasted Ethiopian Bunna (coffee) with high-end cultural Macchiato & fresh Shola milk.',
      0,
      stars: 4.8,
      phone: '971223344',
      telegram: 'hajitraditional',
      payments: const ['Telebirr', 'Cash'],
      landmark: 'Adjacent to Mercer Mall, Piazza',
      latitude: 9.0233,
      longitude: 38.7451,
      ownerName: 'Haji Mohammed',
      hours: List.filled(7, '06:00–21:00'),
    ),
    Spot(
      'gerjihardware',
      'Gerji Hardware / ኮንስትራክሽን',
      'Hardware',
      'Gerji',
      'Complete line of construction scaffolding, metal wiring, cement mixers, and local steel tools.',
      1,
      stars: 4.5,
      phone: '911883344',
      payments: const ['CBE Birr', 'Cash'],
      landmark: 'Gerji Imperial road, opposite Total Energies',
      latitude: 9.0115,
      longitude: 38.7990,
      ownerName: 'Tefera Worku',
      hours: const [
        '08:00–18:00',
        '08:00–18:00',
        '08:00–18:00',
        '08:00–18:00',
        '08:00–18:00',
        '08:00–13:00',
        'Closed',
      ],
    ),
    ..._sampleProviders(),
  ];
  var reviews = [
    Review(
      'habesha',
      'Selamawit T.',
      5,
      'The coffee and atmosphere were incredible. A true Ethiopian experience. The jebena coffee service is handled with so much grace and respect for tradition. Truly top-tier service.',
      helpfulCount: 12,
    ),
    Review(
      'habesha',
      'Dawit B.',
      4,
      'Perfect spot for business meetings. Quiet, elegant, and the snacks are authentic and delicious. Highly recommended for anyone looking for a premium experience in Addis.',
      helpfulCount: 4,
    ),
    Review(
      'abyssinia',
      'Brook Kebede',
      4,
      'Authentic flavors and great service. Highly recommended for family dinners.',
    ),
    Review(
      'lalibela',
      'Dawit B.',
      4,
      'Quiet, elegant, and the snacks are delicious.',
    ),
    Review(
      'tomoca',
      'Chala',
      5,
      'The absolute best traditional coffee in Addis! / በጣም የሚገርም ቡና!',
    ),
    Review(
      'gerjihardware',
      'Dawit',
      4,
      'Got all the construction tools I needed quickly.',
    ),
  ];
  Set<String> saved = {};
  bool dark = false;
  String profile = '';
  int language = 0;
  Map<String, int> views = {};

  // Account and onboarding state ported from the Kotlin onboarding view model.
  String role = '';
  String accountName = '';
  String accountPhone = '';
  bool onboarded = false;
  bool locationGranted = false;
  int landingTab = 0;

  Embeddings? _model;
  Embeddings? get model => _model;
  late final ai = ShopAI(this);
  final AiApi api;
  late final assistant = DirectoryAssistant(this);

  void enableModel(Embeddings model) {
    if (_model != null) return;
    _model = model;
    notifyListeners();
  }

  final chats = <ChatConversation>[];

  String get _chatStorageKey {
    final account = online ? store?.userId : null;
    return account == null ? 'chat.history.v1' : 'chat.history.v1:$account';
  }

  void loadChats() {
    chats.clear();
    final raw = prefs.getString(_chatStorageKey);
    if (raw == null) return;
    try {
      final data = jsonDecode(raw);
      final saved = data is Map ? data['chats'] : null;
      if (saved is! List) return;
      for (final item in saved) {
        if (item is! Map) continue;
        final id = item['id'];
        final scope = item['scope'];
        if (id is! String || scope is! String) continue;
        final turns = <ChatTurn>[];
        final savedTurns = item['turns'];
        if (savedTurns is List) {
          for (final turn in savedTurns) {
            if (turn is! Map) continue;
            final restored = ChatTurn.fromStorage(
              Map<String, dynamic>.from(turn),
              this,
            );
            if (restored != null) turns.add(restored);
          }
        }
        if (turns.isEmpty) continue;
        chats.add(
          ChatConversation(
            id: id,
            scope: scope,
            shopId: item['shopId'] is String ? item['shopId'] as String : null,
            turns: turns,
            updatedAt: item['updatedAt'] is int ? item['updatedAt'] as int : 0,
          ),
        );
      }
      chats.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    } on Object {
      chats.clear();
    }
  }

  List<ChatConversation> chatsFor(String scope, String? shopId) => [
    for (final chat in chats)
      if (chat.scope == scope && chat.shopId == shopId) chat,
  ];

  ChatConversation? latestChat(String scope, String? shopId) =>
      chatsFor(scope, shopId).firstOrNull;

  ChatConversation newChat(String scope, String? shopId) => ChatConversation(
    id: const Uuid().v4(),
    scope: scope,
    shopId: shopId,
  );

  Future<void> saveChat(ChatConversation chat) async {
    chat.updatedAt = DateTime.now().millisecondsSinceEpoch;
    chats.removeWhere((c) => c.id == chat.id);
    if (chat.turns.isNotEmpty) {
      if (chat.turns.length > _maxTurnsPerChat) {
        chat.turns.removeRange(0, chat.turns.length - _maxTurnsPerChat);
      }
      chats.add(chat);
    }
    chats.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    if (chats.length > _maxSavedChats) {
      chats.removeRange(_maxSavedChats, chats.length);
    }
    await _writeChats();
  }

  Future<void> deleteChat(ChatConversation chat) async {
    chats.removeWhere((c) => c.id == chat.id);
    await _writeChats();
  }

  Future<void> _writeChats() async {
    bool written;
    try {
      written = await prefs.setString(
        _chatStorageKey,
        jsonEncode({
          'chats': [
            for (final chat in chats)
              {
                'id': chat.id,
                'scope': chat.scope,
                if (chat.shopId != null) 'shopId': chat.shopId,
                'updatedAt': chat.updatedAt,
                'turns': [
                  for (final turn in chat.turns) turn.toStorageJson(),
                ],
              },
          ],
        }),
      );
    } on Exception {
      written = false;
    }
    if (!written && !storageError) {
      storageError = true;
      notifyListeners();
    }
  }

  final talks = <Talk>[];
  bool talksFailed = false;
  bool loadingTalks = false;

  String get myId => online ? (store?.userId ?? '') : 'local';

  String get _talkStorageKey {
    final account = online ? store?.userId : null;
    return account == null ? 'talks.v1' : 'talks.v1:$account';
  }

  void loadTalks() {
    talks.clear();
    talksFailed = false;
    if (online) return;
    final raw = prefs.getString(_talkStorageKey);
    if (raw == null) return;
    try {
      final data = jsonDecode(raw);
      final saved = data is Map ? data['talks'] : null;
      if (saved is! List) return;
      for (final item in saved) {
        final talk = Talk.fromStorage(item);
        if (talk != null) talks.add(talk);
      }
      _sortTalks();
    } on Object {
      talks.clear();
    }
  }

  void _sortTalks() =>
      talks.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  Talk _mergeTalk(Talk incoming) {
    final index = talks.indexWhere((t) => t.id == incoming.id);
    if (index < 0) {
      talks.add(incoming);
      return incoming;
    }
    final existing = talks[index];
    final known = {for (final message in incoming.messages) message.id};
    final kept = [
      for (final message in existing.messages)
        if (!known.contains(message.id)) message,
    ];
    existing.messages
      ..clear()
      ..addAll(incoming.messages)
      ..addAll(kept)
      ..sort((a, b) => a.at.compareTo(b.at));
    return existing;
  }

  Future<void> _writeTalks() async {
    if (online) return;
    bool written;
    try {
      written = await prefs.setString(
        _talkStorageKey,
        jsonEncode({
          'talks': [for (final talk in talks) talk.toStorageJson()],
        }),
      );
    } on Exception {
      written = false;
    }
    if (!written && !storageError) {
      storageError = true;
      notifyListeners();
    }
  }

  Future<Talk?> openTalk(Spot listing) async {
    final db = store;
    if (db == null) {
      final existing = talks
          .where((t) => t.listingId == listing.id && t.customerId == myId)
          .firstOrNull;
      if (existing != null) return existing;
      final talk = Talk(
        id: const Uuid().v4(),
        listingId: listing.id,
        customerId: myId,
        listingName: listing.name,
        customerName: profile.trim(),
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );
      talks.add(talk);
      _sortTalks();
      await _writeTalks();
      notifyListeners();
      return talk;
    }
    if (needsSignIn) return null;
    try {
      final talk = _mergeTalk(await db.startTalk(listing, profile.trim()));
      _sortTalks();
      notifyListeners();
      return talk;
    } catch (_) {
      return null;
    }
  }

  Future<bool> sendTalkMessage(Talk talk, String text) async {
    final body = text.trim();
    if (body.isEmpty) return false;
    final db = store;
    if (db == null) {
      talk.messages.add(
        TalkMessage(
          id: const Uuid().v4(),
          senderId: myId,
          body: body,
          at: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      _sortTalks();
      await _writeTalks();
      notifyListeners();
      return true;
    }
    if (needsSignIn) return false;
    try {
      final message = await db.addTalkMessage(talk, body);
      if (!talk.messages.any((known) => known.id == message.id)) {
        talk.messages.add(message);
        talk.messages.sort((a, b) => a.at.compareTo(b.at));
      }
      _sortTalks();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> refreshTalk(Talk talk) async {
    final db = store;
    if (db == null || needsSignIn) return;
    try {
      final messages = await db.talkMessages(talk.id);
      final known = {for (final message in talk.messages) message.id};
      final added = [
        for (final message in messages)
          if (!known.contains(message.id)) message,
      ];
      if (added.isEmpty) return;
      talk.messages.addAll(added);
      talk.messages.sort((a, b) => a.at.compareTo(b.at));
      _sortTalks();
      notifyListeners();
    } catch (_) {
      // Polling is best effort and keeps the messages already on screen.
    }
  }

  Future<void> refreshTalks() async {
    final db = store;
    if (db == null || needsSignIn || loadingTalks) return;
    loadingTalks = true;
    notifyListeners();
    try {
      final fresh = await db.loadTalks();
      final ids = {for (final talk in fresh) talk.id};
      talks.removeWhere((talk) => !ids.contains(talk.id));
      for (final talk in fresh) {
        _mergeTalk(talk);
      }
      talksFailed = false;
    } catch (_) {
      talksFailed = true;
    } finally {
      loadingTalks = false;
      _sortTalks();
      notifyListeners();
    }
  }

  RealtimeChannel? _talksChannel;
  String? _talksChannelFor;

  // Streams new talks and messages for the signed-in account. Calling it again
  // is a no-op, so pages can safely ask for it before opening a chat.
  void watchTalks() {
    final db = store;
    final id = db?.userId;
    if (db == null || id == null) return;
    if (_talksChannel != null && _talksChannelFor == id) return;
    unwatchTalks();
    final channel = db.client
        .channel('ethio-talks:$id')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'ethio_talk_messages',
          callback: (payload) {
            final row = payload.newRecord;
            final talkId = row['talk_id'];
            if (talkId is! String) return;
            final TalkMessage message;
            try {
              message = SupabaseStore.talkMessage(row);
            } catch (_) {
              return;
            }
            if (!applyIncomingMessage(talkId, message)) refreshTalks();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'ethio_talks',
          callback: (payload) {
            final talkId = payload.newRecord['id'];
            if (talkId is String && talks.any((talk) => talk.id == talkId)) {
              return;
            }
            refreshTalks();
          },
        );
    _talksChannel = channel;
    _talksChannelFor = id;
    channel.subscribe();
  }

  void unwatchTalks() {
    final channel = _talksChannel;
    _talksChannel = null;
    _talksChannelFor = null;
    if (channel != null) store?.client.removeChannel(channel);
  }

  // Adds a message pushed by Realtime. Returns false when the talk is not
  // loaded here yet so the caller can reload the inbox.
  bool applyIncomingMessage(String talkId, TalkMessage message) {
    final talk = talks.where((talk) => talk.id == talkId).firstOrNull;
    if (talk == null) return false;
    if (talk.messages.any((known) => known.id == message.id)) return true;
    talk.messages.add(message);
    talk.messages.sort((a, b) => a.at.compareTo(b.at));
    _sortTalks();
    notifyListeners();
    return true;
  }

  Directory(this.prefs, {Embeddings? model, AiApi? api, this.store})
    : _model = model,
      api = api ?? AiApi(invokeEdge: store?.invokeAi) {
    if (online) {
      spots = [];
      reviews = [];
      _loadGuestSettings();
    } else {
      _loadLocal();
    }
    loadChats();
    loadTalks();
  }

  bool get needsSignIn => online && store?.userId == null;

  void _loadGuestSettings() {
    final raw = prefs.getString('guest.settings.v1');
    if (raw == null) return;
    try {
      final data = jsonDecode(raw);
      if (data is! Map) return;
      if (data['dark'] is bool) dark = data['dark'] as bool;
      final lang = data['language'];
      if (lang is int && lang >= 0 && lang < languages.length) language = lang;
      if (data['saved'] is List) {
        saved = (data['saved'] as List).whereType<String>().toSet();
      }
    } on Object {
      // Corrupt guest settings fall back to defaults.
    }
  }

  Future<void> _saveGuestSettings() async {
    await prefs.setString(
      'guest.settings.v1',
      jsonEncode({
        'dark': dark,
        'language': language,
        'saved': saved.toList(),
      }),
    );
  }

  void _loadLocal() {
    final raw = prefs.getString('directory.v1');
    if (raw == null) return;
    final data = jsonDecode(raw);
    final samples = {for (final s in spots) s.id: s};
    spots = [
      for (final s in data['spots']) Spot.fromJson(s, sample: samples[s['id']]),
    ];
    // Seed legacy installations once. A deleted example must stay deleted.
    if (data['serviceSamplesAdded'] != true) {
      final ids = spots.map((s) => s.id).toSet();
      spots.addAll(
        samples.values.where((s) => s.isService && !ids.contains(s.id)),
      );
    }
    reviews = [for (final r in data['reviews']) Review.fromJson(r)];
    saved = Set<String>.from(data['saved']);
    views = Map<String, int>.from(data['views']);
    dark = data['dark'] ?? false;
    profile = data['profile'] ?? '';
    language = data['language'] ?? 0;
    role = data['role'] ?? '';
    accountName = data['accountName'] ?? '';
    accountPhone = data['accountPhone'] ?? '';
    onboarded = data['onboarded'] ?? true;
    locationGranted = data['locationGranted'] ?? false;
  }
  String tr(String en, String am, String om) => [en, am, om][language];
  Iterable<Spot> get shops => spots.where((s) => s.owned);
  Iterable<Review> get inbox =>
      reviews.where((r) => shops.any((s) => s.id == r.spot));
  Iterable<Review> forSpot(Spot s) => reviews.where((r) => r.spot == s.id);
  Spot? listingFor(String id) {
    for (final s in spots) {
      if (s.id == id) return s;
    }
    return null;
  }
  double rating(Spot s) {
    final ratings = forSpot(s).map((r) => r.rating.toDouble()).toList();
    if (s.stars > 0) ratings.add(s.stars);
    return ratings.isEmpty
        ? 0
        : ratings.reduce((a, b) => a + b) / ratings.length;
  }

  bool isPhoneValid(String phone) {
    final clean = phone.trim().replaceAll(' ', '').replaceAll('-', '');
    return RegExp(r'^[79]\d{8}$').hasMatch(clean);
  }

  final SupabaseStore? store;
  bool get online => store != null;
  final _pending = <String>{};
  Map<String, int> saves = {};
  String? cloudError;
  bool get refreshing => _pending.contains('refresh');

  void dismissError() {
    cloudError = null;
    notifyListeners();
  }

  /// Publish a change to the UI only once PostgreSQL has accepted it.
  Future<bool> _change(
    String key,
    Future<void> Function(SupabaseStore) write,
    VoidCallback commit,
  ) async {
    final db = store;
    if (db == null) {
      commit();
      persist();
      return true;
    }
    if (refreshing ||
        (key == 'refresh' && _pending.isNotEmpty) ||
        !_pending.add(key)) {
      return false;
    }
    cloudError = null;
    notifyListeners();
    try {
      await write(db);
      commit();
      return true;
    } catch (_) {
      cloudError = key == 'refresh'
          ? 'Could not refresh. Check your connection and retry.'
          : 'Could not save changes. Check your connection and listing access, then retry.';
      return false;
    } finally {
      _pending.remove(key);
      notifyListeners();
    }
  }

  Future<bool> refresh() => _change('refresh', (db) => db.load(this), () {});

  Future<bool> completeProfile(
    String selectedRole, {
    String name = '',
    String phone = '',
  }) {
    role = selectedRole;
    accountName = name;
    accountPhone = phone;
    profile = name;
    return _change('profile', (db) => db.saveProfile(this), () {
      landingTab = role == 'owner' ? 3 : 0;
      onboarded = true;
    });
  }

  Future<bool> preferences({String? name, int? locale, bool? night}) {
    if (needsSignIn) {
      if (name != null) profile = name;
      if (locale != null) language = locale;
      if (night != null) dark = night;
      notifyListeners();
      return _saveGuestSettings().then((_) => true);
    }
    return _change(
      'profile',
      (db) async {
        await db.client
            .from('ethio_profiles')
            .update({
              if (name != null) 'display_name': name,
              if (locale != null) 'language': locale,
              if (night != null) 'dark': night,
            })
            .eq('id', db.uid)
            .select('id')
            .single();
      },
      () {
        if (name != null) profile = name;
        if (locale != null) language = locale;
        if (night != null) dark = night;
      },
    );
  }

  String newListingId() => online
      ? const Uuid().v4()
      : DateTime.now().microsecondsSinceEpoch.toString();

  Future<bool> saveListing(Spot s, Spot? original) {
    if (original != null && (!original.owned || !spots.contains(original))) {
      return Future.value(false);
    }
    return _change(
      'listing:${s.id}',
      (db) => original == null
          ? db.insert(s)
          : db.update(s.id, SupabaseStore.listingRow(s)),
      () {
        if (original != null) {
          spots[spots.indexOf(original)] = s;
        } else if (online) {
          spots.insert(0, s);
        } else {
          spots.add(s);
        }
      },
    );
  }

  Future<bool> deleteShop(Spot shop) {
    if (!shop.owned || !spots.contains(shop)) return Future.value(false);
    return _change('listing:${shop.id}', (db) => db.delete(shop), () {
      spots.remove(shop);
      reviews.removeWhere((review) => review.spot == shop.id);
      views.remove(shop.id);
      saves.remove(shop.id);
      saved.remove(shop.id);
    });
  }

  void setShopPin(Spot shop, MapPoint pin) {
    if (!shop.owned || shop.mobileOnly || !spots.contains(shop)) return;
    _change(
      'listing:${shop.id}',
      (db) => db.update(shop.id, {
        'latitude': pin.latitude,
        'longitude': pin.longitude,
      }),
      () {
        shop._pin = pin;
      },
    );
  }

  void visibility(Spot s, bool value) {
    if (!s.owned || !spots.contains(s)) return;
    _change('listing:${s.id}', (db) => db.update(s.id, {'live': value}), () {
      s.live = value;
    });
  }

  void bookmark(Spot s) {
    final add = !saved.contains(s.id);
    if (needsSignIn) {
      if (add) {
        saved.add(s.id);
      } else {
        saved.remove(s.id);
      }
      _saveGuestSettings();
      notifyListeners();
      return;
    }
    _change(
      'bookmark:${s.id}',
      (db) => db.toggle('ethio_bookmarks', 'listing_id', s.id, add),
      () {
        if (add) {
          saved.add(s.id);
        } else {
          saved.remove(s.id);
        }
        if (online && s.owned) {
          saves[s.id] = (saves[s.id] ?? 0) + (add ? 1 : -1);
        }
      },
    );
  }

  Future<void> view(Spot s) async {
    if (needsSignIn) return;
    if (!online) {
      views[s.id] = (views[s.id] ?? 0) + 1;
      await persist();
    } else if (!s.owned && s.live) {
      try {
        await store!.recordView(s);
      } catch (_) {
        // A failed analytics event must not prevent opening a listing.
      }
    }
  }

  void helpful(Review r) {
    final add = !r.helpful;
    if (needsSignIn) {
      r.helpful = add;
      notifyListeners();
      return;
    }
    _change(
      'vote:${r.id}',
      (db) => db.toggle('ethio_votes', 'review_id', r.id, add),
      () {
        r.helpful = add;
      },
    );
  }

  Future<bool> reply(Review r, String text) =>
      _change('reply:${r.id}', (db) => db.reply(r, text), () {
        r.reply = text;
      });

  Future<bool> addReview(
    String spotId,
    int stars,
    String feedback,
    String name, {
    String photo = '',
  }) {
    final author = name.trim();
    final r = Review(
      spotId,
      author.isEmpty ? 'Anonymous Merchant' : author,
      stars,
      feedback.trim(),
      id: online ? const Uuid().v4() : '',
      photo: photo,
      at: DateTime.now().millisecondsSinceEpoch,
    );
    return _change('review:$spotId', (db) => db.review(r), () {
      reviews.insert(0, r);
    });
  }

  Future<void> signOut() async {
    if (online) {
      try {
        await store!.client.auth.signOut(scope: SignOutScope.local);
      } catch (_) {
        cloudError = 'Could not sign out. Try again.';
        notifyListeners();
        return;
      }
      unwatchTalks();
      return;
    }
    onboarded = false;
    role = '';
    accountName = '';
    accountPhone = '';
    locationGranted = false;
    landingTab = 0;
    chats.clear();
    await prefs.remove(_chatStorageKey);
    talks.clear();
    await prefs.remove(_talkStorageKey);
    persist();
  }

  bool storageError = false;

  Future<void> persist() async {
    if (online) throw StateError("Cloud data must use scoped writes");
    notifyListeners();
    bool written;
    try {
      written = await prefs.setString(
        'directory.v1',
        jsonEncode({
          'spots': spots,
          'serviceSamplesAdded': true,
          'reviews': reviews,
          'saved': saved.toList(),
          'dark': dark,
          'language': language,
          'profile': profile,
          'views': views,
          'role': role,
          'accountName': accountName,
          'accountPhone': accountPhone,
          'onboarded': onboarded,
          'locationGranted': locationGranted,
        }),
      );
    } on Exception {
      written = false;
    }
    if (storageError == written) {
      storageError = !written;
      notifyListeners();
    }
  }
}
