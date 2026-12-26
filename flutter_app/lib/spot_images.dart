part of 'main.dart';

class SpotImage extends StatelessWidget {
  final Spot spot;
  const SpotImage(this.spot, {super.key});
  @override
  Widget build(BuildContext context) {
    if (spot.image.isNotEmpty) {
      return listingPhoto(spot.image, fit: BoxFit.cover);
    }
    if (spot.isService) return _ServiceImage(spot.category);
    if (spot.photo < 0) {
      // CanvasKit's mipmap sampling (the Image default, medium) drops or
      // smears scaled images, so bundled art is drawn with bilinear sampling.
      return Image.asset(
        'assets/highlands.jpg',
        fit: BoxFit.cover,
        filterQuality: FilterQuality.low,
      );
    }
    // Show one of the four photos in the bundled collage whole, so the
    // 512 px tile keeps its full resolution instead of being cropped smaller.
    final alignment = Alignment(
      spot.photo.isEven ? -1 : 1,
      spot.photo < 2 ? -1 : 1,
    );
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: ClipRect(
          child: Align(
            alignment: alignment,
            widthFactor: .5,
            heightFactor: .5,
            child: Image.asset(
              'assets/places.jpg',
              width: 1024,
              height: 1024,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.low,
            ),
          ),
        ),
      ),
    );
  }
}

class SpotHero extends StatelessWidget {
  final Spot spot;
  const SpotHero(this.spot, {super.key});
  @override
  Widget build(BuildContext context) {
    if (spot.image.isEmpty) return SpotImage(spot);
    return LayoutBuilder(
      builder: (context, constraints) {
        final roomy = constraints.maxHeight >= 160;
        return Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: pine),
            // A blurred copy fills the frame so the whole photo can sit inside
            // it without cropping people out of tall uploads.
            ClipRect(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 34, sigmaY: 34),
                child: Transform.scale(
                  scale: 1.35,
                  child: listingPhoto(spot.image, fit: BoxFit.cover),
                ),
              ),
            ),
            const ColoredBox(color: Color(0x3d101a16)),
            if (roomy)
              Center(child: listingPhoto(spot.image, fit: BoxFit.contain)),
          ],
        );
      },
    );
  }
}
