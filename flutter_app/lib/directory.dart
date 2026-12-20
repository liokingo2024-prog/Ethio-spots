import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  };
  factory Spot.fromJson(Map<String, dynamic> m) => Spot(
    m['id'],
    m['name'],
    m['category'],
    m['area'],
    m['about'],
    m['photo'],
    stars: m['stars'],
    owned: m['owned'],
    live: m['live'],
    phone: m['phone'],
    telegram: m['telegram'],
    whatsapp: m['whatsapp'],
    image: m['image'],
    hours: List<String>.from(m['hours']),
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
  });
  final String spot, author, note;
  final int rating;
  String reply;
  bool helpful;
  Map<String, dynamic> toJson() => {
    'spot': spot,
    'author': author,
    'rating': rating,
    'note': note,
    'reply': reply,
    'helpful': helpful,
  };
  factory Review.fromJson(Map<String, dynamic> m) => Review(
    m['spot'],
    m['author'],
    m['rating'],
    m['note'],
    reply: m['reply'],
    helpful: m['helpful'],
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
      hours: List.filled(7, '09:00–17:00'),
    ),
    Spot(
      'habesha',
      'Habesha Excellence',
      'Dining',
      'Bole',
      'Sample traditional stews served on fresh injera with live kirar and masinqo performances in the evening.',
      2,
      stars: 4.9,
      phone: '911234567',
      owned: true,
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
    ),
    Spot(
      'unity',
      'Unity Park',
      'Culture',
      'Grand Palace',
      'Explore the palace grounds, gardens and exhibits that tell the story of Ethiopia’s past and present.',
      1,
      stars: 4.6,
    ),
    Spot(
      'abyssinia',
      'Abyssinia Restaurant',
      'Dining',
      'Kazanchis',
      'Gather around a shared platter of seasonal vegetables, slow-cooked lentils and spicy wot.',
      2,
      stars: 4.8,
      owned: true,
    ),
    Spot(
      'lalibela',
      'Lalibela Cafe',
      'Coffee',
      'Bole',
      'Freshly roasted coffee, a traditional jebena service and a quiet place to meet friends.',
      0,
      stars: 4.7,
      owned: true,
    ),
  ];
  var reviews = [
    Review(
      'habesha',
      'Selamawit T.',
      5,
      'The coffee and atmosphere were incredible. The jebena service is handled with so much care.',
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
      'The best traditional coffee in Addis! በጣም የሚገርም ቡና!',
    ),
  ];
  Set<String> saved = {};
  bool dark = false;
  String profile = '';
  int language = 0;
  Map<String, int> views = {};

  Directory(this.prefs) {
    final raw = prefs.getString('directory.v1');
    if (raw == null) return;
    final data = jsonDecode(raw);
    spots = [for (final s in data['spots']) Spot.fromJson(s)];
    reviews = [for (final r in data['reviews']) Review.fromJson(r)];
    saved = Set<String>.from(data['saved']);
    views = Map<String, int>.from(data['views']);
    dark = data['dark'];
    profile = data['profile'];
    language = data['language'];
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

  void bookmark(Spot s) {
    if (!saved.add(s.id)) saved.remove(s.id);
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
