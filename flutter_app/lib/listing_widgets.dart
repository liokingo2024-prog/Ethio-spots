part of 'main.dart';

String serviceModeLabel(Directory d, String? mode) => switch (mode) {
  'mobile' => d.tr('Comes to you', 'ወደ እርስዎ ይመጣል', 'Gara keessan dhufa'),
  'both' => d.tr('Both', 'ሁለቱም', 'Lamaan'),
  _ => d.tr('On-site', 'በሥራ ቦታ', 'Bakka hojii'),
};

String priceTypeLabel(Directory d, String type) => switch (type) {
  'range' => d.tr('Range', 'የዋጋ ክልል', 'Daangaa gatii'),
  'starting_from' => d.tr('Starting from', 'መነሻ ዋጋ', 'Gatii jalqabaa'),
  _ => d.tr('Fixed', 'ቋሚ', 'Murtaa’aa'),
};

String serviceCategoryLabel(Directory d, String category) => switch (category) {
  'Phone repair' => d.tr(category, 'የስልክ ጥገና', 'Suphaa bilbilaa'),
  'Plumbing' => d.tr(category, 'የውኃ ቧንቧ ጥገና', 'Suphaa ujummoo bishaanii'),
  'Electrical' => d.tr(category, 'ኤሌክትሪክ', 'Elektirikii'),
  'Mechanic' => d.tr(category, 'መካኒክ', 'Makaanikaa'),
  'Laundry' => d.tr(category, 'ልብስ ማጠብ', 'Miiccaa uffataa'),
  'Other service' => d.tr(category, 'ሌላ አገልግሎት', 'Tajaajila biraa'),
  _ => category,
};

const _serviceIcons = <String, IconData>{
  'Cleaning': Icons.cleaning_services,
  'Painting': Icons.format_paint,
  'Carpentry': Icons.carpenter,
  'Masonry': Icons.construction,
  'Welding': Icons.handyman,
  'Roofing': Icons.roofing,
  'Tiling': Icons.grid_on,
  'AC repair': Icons.ac_unit,
  'Appliance repair': Icons.kitchen,
  'Electronics repair': Icons.devices,
  'Computer repair': Icons.computer,
  'Generator repair': Icons.power,
  'Solar installation': Icons.solar_power,
  'Internet installation': Icons.wifi,
  'TV mounting': Icons.tv,
  'Locksmith': Icons.lock,
  'Glass & Aluminium': Icons.window,
  'Water tank cleaning': Icons.water_drop,
  'Borehole drilling': Icons.waves,
  'Pest control': Icons.pest_control,
  'Moving & Delivery': Icons.local_shipping,
  'Car wash': Icons.local_car_wash,
  'Towing': Icons.local_shipping,
  'Tire repair': Icons.tire_repair,
  'Barber': Icons.content_cut,
  'Hair & Beauty': Icons.spa,
  'Massage': Icons.spa,
  'Tailoring': Icons.checkroom,
  'Catering': Icons.restaurant,
  'Event decoration': Icons.celebration,
  'Photography': Icons.photo_camera,
  'Videography': Icons.videocam,
  'Tutoring': Icons.school,
  'Home care': Icons.health_and_safety,
  'Gardening': Icons.yard,
  'IT support': Icons.support_agent,
  'Printing': Icons.print,
};

String servicePrice(Directory d, Spot s) =>
    s.priceType == 'starting_from' && s.priceMin != null
    ? d.tr(
        s.priceLabel,
        'ከ${formatBirr(s.priceMin!)} ብር ጀምሮ',
        'Birrii ${formatBirr(s.priceMin!)} irraa',
      )
    : s.priceLabel.replaceAll('Birr', d.tr('Birr', 'ብር', 'Birrii'));

class _ServiceSummary extends StatelessWidget {
  final Directory d;
  final Spot spot;
  const _ServiceSummary(this.d, this.spot);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mode = spot.serviceMode == 'both'
        ? d.tr('On-site & mobile', 'በሁለቱም ቦታ', 'Bakka lamaanuu')
        : serviceModeLabel(d, spot.serviceMode);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 7),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: scheme.primary.withValues(alpha: .10),
          ),
          child: Text(
            "${d.tr('Service', 'አገልግሎት', 'Tajaajila')} · $mode",
            style: strong.copyWith(fontSize: 11, color: scheme.primary),
          ),
        ),
        if (spot.priceLabel.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              servicePrice(d, spot),
              style: strong.copyWith(fontSize: 14),
            ),
          ),
      ],
    );
  }
}

class _ServiceImage extends StatelessWidget {
  final String category;
  const _ServiceImage(this.category);

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (category) {
      'Phone repair' => (
        Icons.phonelink_setup_rounded,
        const Color(0xff216450),
      ),
      'Plumbing' => (Icons.plumbing_rounded, const Color(0xff1c5763)),
      'Electrical' => (
        Icons.electrical_services_rounded,
        const Color(0xff815428),
      ),
      'Mechanic' => (Icons.car_repair_rounded, const Color(0xff424c50)),
      'Laundry' => (
        Icons.local_laundry_service_outlined,
        const Color(0xff47624b),
      ),
      _ => (
        _serviceIcons[category] ?? Icons.home_repair_service_outlined,
        pine,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(color, paper, .18)!, color],
        ),
      ),
      child: LayoutBuilder(
        builder: (_, constraints) {
          final size = constraints.biggest.shortestSide;
          return Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                bottom: -size * .4,
                left: -size * .22,
                child: Icon(
                  icon,
                  size: size * 1.45,
                  color: Colors.white.withValues(alpha: .07),
                ),
              ),
              Center(
                child: Icon(icon, size: size * .46, color: paper),
              ),
            ],
          );
        },
      ),
    );
  }
}
