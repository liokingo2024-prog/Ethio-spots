part of 'directory.dart';

const serviceCategories = [
  'Phone repair',
  'Plumbing',
  'Electrical',
  'Mechanic',
  'Laundry',
  'Cleaning',
  'Painting',
  'Carpentry',
  'Masonry',
  'Welding',
  'Roofing',
  'Tiling',
  'AC repair',
  'Appliance repair',
  'Electronics repair',
  'Computer repair',
  'Generator repair',
  'Solar installation',
  'Internet installation',
  'TV mounting',
  'Locksmith',
  'Glass & Aluminium',
  'Water tank cleaning',
  'Borehole drilling',
  'Pest control',
  'Moving & Delivery',
  'Car wash',
  'Towing',
  'Tire repair',
  'Barber',
  'Hair & Beauty',
  'Massage',
  'Tailoring',
  'Catering',
  'Event decoration',
  'Photography',
  'Videography',
  'Tutoring',
  'Home care',
  'Gardening',
  'IT support',
  'Printing',
  'Other service',
];

class ListingItem {
  final String name;
  final num price;
  const ListingItem(this.name, this.price);

  Map<String, Object> toJson() => {'name': name, 'price': price};
}

String formatBirr(num amount) {
  final parts = amount.toStringAsFixed(2).split('.');
  final whole = parts.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return parts.last == '00' ? whole : '$whole.${parts.last}';
}

// New instances per directory because visibility and map pins are editable.
List<Spot> _sampleProviders() => [
  Spot(
    'sebeta-screen',
    'Selam Phone Repair',
    'Phone repair',
    'Sebeta',
    'Phone screen repair, charging ports and battery replacement near Sebeta bus station. Screen prices depend on the model.',
    -1,
    listingType: 'service',
    serviceMode: 'on_site',
    priceType: 'range',
    priceMin: 1500,
    priceMax: 3000,
    contactPhone: '911000101',
    owned: true,
    stars: 4.7,
    latitude: 8.911,
    longitude: 38.622,
  ),
  Spot(
    'bole-plumber',
    'Dawit Mobile Plumbing',
    'Plumbing',
    'Bole',
    'On-call plumber for leaking pipes, blocked drains and water tank repairs. Call to confirm the visit fee and parts.',
    -1,
    listingType: 'service',
    serviceMode: 'mobile',
    serviceAreas: const ['Bole', 'Gerji', 'Yeka'],
    isEmergency: true,
    priceType: 'starting_from',
    priceMin: 200,
    contactPhone: '911000102',
    owned: true,
    stars: 4.8,
  ),
  Spot(
    'adama-auto',
    'Abdi Auto Care',
    'Mechanic',
    'Adama',
    'Car mechanic offering garage inspections, battery checks and roadside assistance along the Adama–Modjo road.',
    -1,
    listingType: 'service',
    serviceMode: 'both',
    serviceAreas: const ['Adama', 'Modjo'],
    priceType: 'starting_from',
    priceMin: 600,
    contactPhone: '911000103',
    owned: true,
    stars: 4.6,
    latitude: 8.54,
    longitude: 39.27,
  ),
  Spot(
    'hawassa-laundry',
    'Tana Laundry',
    'Laundry',
    'Hawassa',
    'Wash and fold with pickup and delivery in Hawassa. Fixed price per kilogram.',
    -1,
    listingType: 'service',
    serviceMode: 'mobile',
    serviceAreas: const ['Hawassa', 'Tabor'],
    priceType: 'fixed',
    priceMin: 120,
    contactPhone: '911000104',
    owned: true,
    stars: 4.5,
  ),
];
