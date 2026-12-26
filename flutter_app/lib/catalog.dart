part of 'directory.dart';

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
  'Transport',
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
