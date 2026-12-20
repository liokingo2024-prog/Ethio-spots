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

Build a static web version with `flutter build web --no-web-resources-cdn`. Serve the contents of `build/web` from an HTTP server, such as `python3 -m http.server 3999 --directory build/web`.

## Try it

- **Explore** searches titles, neighborhoods, categories and descriptions. Open a place to see its hours, leave a review, or get directions.
- **Saved** keeps local bookmarks. Hiding a shop removes it from the visible collection until the shop is listed again.
- **Studio** shows activity on this device. Edit the sample shops, add one with a weekly schedule, or answer a review. Phone numbers use the nine local digits after +251.
- **Profile** sets a display name, theme and navigation language. English, Amharic and Afaan Oromoo are available for navigation. Forms and sample listings are in English.

## Scope

This is a local demo with a shared collection per device or browser origin. Anyone using that collection can access Studio. It has no remote authentication, owner verification or cloud synchronization. Changing the display name leaves local content intact. Clearing app or site storage removes changes. Photos are stored in the local preferences record, so large collections may exceed browser storage limits.

Places, ratings, hours and contact details are examples. The highland landscape comes from the Kotlin app. The other four images are AI-generated illustrations of categories. They do not document specific venues. External calls, maps and messaging links require compatible apps or a browser.

The bundled Fraunces, Manrope and Noto Sans Ethiopic fonts include their respective licenses in `fonts/`.
