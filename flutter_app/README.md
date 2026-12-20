# Ethio-spots

A Flutter guide to Addis Ababa. The Flutter project lives alongside the original Kotlin Android project and uses its own application ID.

## Run

Use Flutter 3.35.7 with Dart 3.9.2. From this directory, run

```sh
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter run -d chrome
```

For Android, use JDK 17 or 21, SDK Platform 36, and NDK 27.0.12077973. Accept the required licenses with Android SDK Manager, connect a device or emulator and run `flutter run -d <device-id>`. Use `flutter build apk --debug` for a development APK. Configure your own release signing before distribution.

Build a static web version with `flutter build web`. Serve the contents of `build/web` from an HTTP server, such as `python3 -m http.server 3999 --directory build/web`.

## Try it

- **Onboarding** opens on first launch over the highland landscape: get started, sign in or continue with Google, then pick a role. Customers confirm their name, a nine-digit phone number starting with 7 or 9 and location permission. Shop owners walk through three steps: business essentials (name, description, category, storefront photo), weekly hours with payment badges, then an interactive OpenStreetMap map where tapping drops the shop pin (coordinates are shown live), plus a landmark and Telegram link. Finishing syncs the shop with its pin and lands in Studio. Signing out returns to onboarding.
- **Explore** searches titles, neighborhoods, categories and descriptions, with category suggestions as you type. Sort by nearest, highest rated or saved only. The header menu opens the app drawer with Dashboard, Shop Management, Review Management, Saved Spots, Discovery Home, language, theme, About App and Sign Out. Open a place for its landmark, hours with an open/closed indicator, accepted payments, Telegram/WhatsApp/Call shortcuts, an inline review form with rating breakdown, and a Location tab with an interactive OpenStreetMap map pinned to the spot, its coordinates, directions and copy address.
- **Saved** is the collection of bookmarked spots, two columns wide on large screens, with per-category actions (Get Directions, Book a Guide, View Exhibition) and details.
- **Studio** shows activity on this device, quick links to the Dashboard, Manage Your Shops and Review Management screens, the review inbox, and your shops with Live/Pending badges. Edit the sample shops, add one with a weekly schedule, payment methods and a shop location picked by tapping or panning the map, or answer a review. Phone numbers use the nine local digits after +251.
- **Dashboard** and management screens show the Kotlin app's welcome header, view/likes/rating cards, sample reviews, review distribution filters (All Reviews, With Photos, Critical, Positive), shop cards with Live/Pending status, delete and expand actions.
- **Profile** sets a display name, theme and navigation language. English, Amharic and Afaan Oromoo are available for navigation and the onboarding flow, which mirrors the Kotlin app's translated strings. Forms and sample listings are in English.

## Scope

This is a local demo with a shared collection per device or browser origin. The account shown in Profile and Dashboard is local only; it is not verified. Anyone using that collection can access Studio and the management screens. It has no remote authentication, owner verification or cloud synchronization. Changing the display name leaves local content intact. Clearing app or site storage removes changes. Photos are stored in the local preferences record, so large collections may exceed browser storage limits.

Places, ratings, hours and contact details are examples. The highland landscape comes from the Kotlin app. The other four images are AI-generated illustrations of categories. They do not document specific venues. Maps use OpenStreetMap raster tiles loaded from `tile.openstreetmap.org`; they need an internet connection and fall back to an empty grid offline. External calls, map tiles and messaging links require compatible apps or a browser.

The bundled Fraunces, Manrope and Noto Sans Ethiopic fonts include their respective licenses in `fonts/`.
