import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ai_api.dart';
import 'embeddings.dart';

part 'shop_ai.dart';
part 'listing_draft.dart';
part 'assistant_data.dart';
part 'assistant_tools.dart';

const categories = [
  'Coffee',
  'Culture',
  'Nature',
  'Dining',
  'Shopping',
  'Hotel',
  'Pharmacy',
  'Hardware',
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
    this.phone = '',
    this.telegram = '',
    this.whatsapp = '',
    this.image = '',
    this.hours = standardHours,
    this.payments = const [],
    this.landmark = '',
    this.latitude = 9.0192,
    this.longitude = 38.7525,
    this.ownerName = '',
  });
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
  final double latitude, longitude;
  final String ownerName;

  // The editor starts at the city center until a shop pin is chosen.
  bool get hasPin => (latitude != 9.0192 || longitude != 38.7525) &&
      latitude.abs() <= 90 && longitude.abs() <= 180;

  String get address => landmark.isEmpty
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
    'telegram': telegram,
    'whatsapp': whatsapp,
    'image': image,
    'hours': hours,
    'payments': payments,
    'landmark': landmark,
    'latitude': latitude,
    'longitude': longitude,
    'ownerName': ownerName,
  };
  factory Spot.fromJson(Map<String, dynamic> m) => Spot(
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
    telegram: m['telegram'] ?? '',
    whatsapp: m['whatsapp'] ?? '',
    image: m['image'] ?? '',
    hours: List<String>.from(m['hours'] ?? standardHours),
    payments: List<String>.from(m['payments'] ?? const []),
    landmark: m['landmark'] ?? '',
    latitude: (m['latitude'] ?? 9.0192).toDouble(),
    longitude: (m['longitude'] ?? 38.7525).toDouble(),
    ownerName: m['ownerName'] ?? '',
  );
}

class Review {
  Review(
    this.spot,
    this.author,
    this.rating,
    this.note, {
    this.reply = '',
    this.helpful = false,
    this.photo = '',
    this.helpfulCount = 0,
    this.at = 0,
  });
  final String spot, author, note;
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

  // Test credentials have a session lifetime. They never enter directory.v1.
  AiConnection? _connection = AiConnection.buildDefault;
  AiConnection? get connection => _connection;

  void configureAi(AiConnection? value) {
    _connection = value;
    notifyListeners();
  }

  void enableModel(Embeddings model) {
    if (_model != null) return;
    _model = model;
    notifyListeners();
  }

  Directory(this.prefs, {Embeddings? model, AiApi? api})
    : _model = model, api = api ?? AiApi() {
    final raw = prefs.getString('directory.v1');
    if (raw == null) return;
    final data = jsonDecode(raw);
    spots = [for (final s in data['spots']) Spot.fromJson(s)];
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
  double rating(Spot s) {
    final ratings = forSpot(s).map((r) => r.rating.toDouble()).toList();
    if (s.stars > 0) ratings.add(s.stars);
    return ratings.isEmpty
        ? 0
        : ratings.reduce((a, b) => a + b) / ratings.length;
  }

  bool isPhoneValid(String phone) {
    final clean = phone.trim().replaceAll(' ', '').replaceAll('-', '');
    return clean.length == 9 && (clean.startsWith('9') || clean.startsWith('7'));
  }

  void bookmark(Spot s) {
    if (!saved.add(s.id)) saved.remove(s.id);
    persist();
  }

  void addReview(
    String spotId,
    int stars,
    String feedback,
    String name, {
    String photo = '',
  }) {
    final author = name.trim();
    reviews.insert(
      0,
      Review(
        spotId,
        author.isEmpty ? 'Anonymous Merchant' : author,
        stars,
        feedback.trim(),
        photo: photo,
        at: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    persist();
  }

  void signOut() {
    _connection = AiConnection.buildDefault;
    onboarded = false;
    role = '';
    accountName = '';
    accountPhone = '';
    locationGranted = false;
    landingTab = 0;
    persist();
  }

  bool storageError = false;

  Future<void> persist() async {
    notifyListeners();
    bool written;
    try {
      written = await prefs.setString(
        'directory.v1',
        jsonEncode({
          'spots': spots,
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
