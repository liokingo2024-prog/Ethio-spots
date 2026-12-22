# Ethio-spots

A Flutter guide to places and service providers in Ethiopia. The Flutter project lives alongside the original Kotlin Android project and uses its own application ID.

## Supabase setup

The web app uses Supabase Auth, Postgres and the Data API. Start with an empty project or inspect existing objects before applying the two migrations in [supabase/migrations](../supabase/migrations). Run these commands from the repository root with an authenticated Supabase CLI.

```sh
supabase link --project-ref txwjghrwbxeruhimkxcg
supabase db push --dry-run
supabase db push
```

Enable Email in Authentication. Set the site URL to the deployed Pages URL, including the repository subpath and trailing slash. Allow that exact URL, its `?recovery=1` variant and the development equivalents `http://localhost:3999/` and `http://localhost:3999/?recovery=1`. Email confirmations and password reset links use PKCE. Open them in the browser that started the request.

Flutter and GitHub Pages use the public client settings for project `txwjghrwbxeruhimkxcg` in [supabase_auth.dart](lib/supabase_auth.dart) by default. To target another project, set both `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` as repository Actions variables or pass both as Flutter `--dart-define` options. The web build offers Google sign-in by default. Set `SUPABASE_GOOGLE_ENABLED=false` to hide it. Server-side AI defaults to off. The deployment workflow stops before publishing if only one override is supplied. All Flutter build variables are public. Keep database passwords, access tokens, service-role keys and AI keys out of the web build and repository.

### Google sign-in for web

1. In [Google Auth Platform](https://console.cloud.google.com/auth/clients), configure the app's branding and audience. If the audience is in testing, add the Google accounts that will test it.
2. Create a **Web application** OAuth client. Use `https://liokingo2024-prog.github.io` for the deployed JavaScript origin and `https://txwjghrwbxeruhimkxcg.supabase.co/auth/v1/callback` for the authorized redirect URI.
3. In [Supabase Auth providers](https://supabase.com/dashboard/project/txwjghrwbxeruhimkxcg/auth/providers), open **Google**, enable it, enter the web client ID and client secret, and save. The secret belongs only in the provider configuration.
4. In [Supabase URL Configuration](https://supabase.com/dashboard/project/txwjghrwbxeruhimkxcg/auth/url-configuration), allow `https://liokingo2024-prog.github.io/Ethio-spots/` and use it as the site URL. Add `http://localhost:3999/` for local tests.
5. Choose **Continue with Google** on either account form. The app checks the provider setting on every tap, then starts Supabase OAuth with PKCE in the same tab. New accounts select a role. Returning accounts load their directory. Enabling the provider after deploying this version requires no rebuild.

The sign-in button uses [Google's G icon](https://www.gstatic.com/images/branding/product/2x/googleg_48dp.png), bundled with the app.

### Data and permissions

- Signed-in users can see visible listings and reviews. Owners can also see their own hidden listings and manage them. The profile role sets the initial screen. Postgres checks ownership with the authenticated user's ID. Only listing owners can write review replies.
- Profiles, bookmarks and helpful votes are private. Owners see aggregate bookmark counts and views from other accounts. Opening a listing records a view. Explore's refresh button reloads the directory, reviews, activity, bookmarks and preferences. The SDK restores the session after reload. Sign-out clears this device's session and discards its navigation stack.
- Cloud mode starts with the project's rows. It leaves old local listings, simulated owners, reviews and photos on their original device. No old record is automatically assigned to a real account or published.
- Listing and review photos accept a public HTTPS URL. The external image host must allow web access from the app origin. No image bytes, Supabase Storage buckets or third-party upload tokens are used. The photo host can receive standard browser image requests. Use public links that do not contain credentials.

### Optional server-side AI

Deploy `supabase functions deploy ethio-ai` from the repository root after applying the quota migration. Set `ETHIO_AI_KEY` and `ETHIO_AI_MODEL` in Supabase Edge Function secrets. Set `ETHIO_AI_BASE_URL` to the trusted HTTPS API prefix for an OpenAI-compatible model if needed. It defaults to `https://api.openai.com/v1`. The function checks each caller with Supabase Auth and the database, then forwards the prompt and allowed tool definitions to the model. Each account can make 60 model requests per UTC day. Tool rounds each count as a request. Set a spending limit with the model provider before public use.

Select **Supabase** in AI settings to test the function. Enable `SUPABASE_AI_ENABLED=true` at build time to make it the default. Chat, tool results and test credentials stay out of the database. Search works without the function.

### Verification

Run `deno test supabase/functions/ethio-ai/index_test.ts` from the repository root. For the integration test use a disposable local Supabase stack with migrations applied and automatic confirmation enabled. From `flutter_app`, run `flutter test test/supabase_check.dart --dart-define=SUPABASE_PUBLISHABLE_KEY="$SUPABASE_PUBLISHABLE_KEY"`. This test creates two local accounts. It only connects to loopback, on port 54321 by default. Override `LOCAL_SUPABASE_PORT` for a different local stack.

## Run

Use Flutter 3.35.7 with Dart 3.9.2. From this directory, run

```sh
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter run -d chrome --web-port 3999
```

For Android, use JDK 17 or 21, SDK Platform 36, and NDK 27.0.12077973. Accept the required licenses with Android SDK Manager, connect a device or emulator and run `flutter run -d <device-id>`. Use `flutter build apk --debug` for a development APK. Configure your own release signing before distribution.

Build a static web version with `flutter build web`. Serve the contents of `build/web` from an HTTP server, such as `python3 -m http.server 3999 --directory build/web`.

## Try it

- **Onboarding** opens on first launch. Sign in or register, then pick a role. Customers enter a name and local phone number. Business owners and service providers start in My listings and use the unified editor. Use the menu or Profile to sign out.
- **Explore** searches names, areas, service coverage, categories, descriptions and menu items, with category suggestions as you type. Sort by nearest, highest rated or saved only. The bottom bar and the menu in the Explore header share four tabs — Explore, Saved, My listings and Profile. The menu also shows saved and managed listing counts, language, dark mode, AI settings, app information and sign out. Open a place for its landmark, hours with an open/closed indicator, accepted payments, Telegram/WhatsApp/Call shortcuts, an inline review form with rating breakdown, and a Location tab with an interactive OpenStreetMap map pinned to the spot, its coordinates, directions and copy address.
- **Saved** is the collection of bookmarked spots, two columns wide on large screens, with per-category actions (Get Directions, Book a Guide, View Exhibition) and details.
- **My location** is the crosshair below the zoom buttons. It requests a single device position when tapped. In the shop picker, check the position before saving it as the shop’s pin. In Location it sets a temporary starting point. Choosing a starting point leaves the shop pin unchanged. Web location requires HTTPS or localhost. You can also tap or drag the picker if location access is unavailable.
- **Missing shop pins** show a map overview without a destination marker. Owners can use **Set shop pin** in the Location tab. The app restores known sample locations for matching older records. A pin explicitly saved at the default map center is now kept.
- **My listings** (መዝገቦቼ / Galmeewwan koo) shows the places and services you manage. Search by name, area or category and filter by visibility or missing map pins. **Visible in Explore** controls public search and chat results. Use **Edit** to update a listing. The three-dot menu lets you preview a listing, manage its pin where applicable, read reviews, open Shop assistant or delete the listing and its local reviews, bookmark and view count.
- **Add listing** starts with a choice of **Physical Place / Shop** or **Service Provider**. Places have a location, hours and optional fixed-price menu items. Services require a contact phone. Choose on-site, mobile or both, set fixed, range or starting prices in Birr and mark on-call availability if applicable. Enter comma-separated coverage areas for mobile visits. Mobile-only listings show these areas and a call button in Location.
- **Reviews** shows feedback for your listings. The badge counts unanswered reviews. Choose a listing and filter by unanswered reviews, photos or star range to find a review and reply. **Activity** summarizes views, bookmarks and review scores for your listings. Select a listing there to see its reviews.
- **Profile** sets a display name, theme and navigation language. English, Amharic and Afaan Oromoo are available for navigation, onboarding, My listings and the listing editor. Sample listings and some secondary screens still use English.

For an isolated demo, run `flutter run -d chrome --dart-define=DEMO_MODE=true` without Supabase defines. Demo data stays in the existing `directory.v1` preferences. Listings without a type load as places. The **Services** chip shows demo providers for phone repair in Sebeta, plumbing in Bole, auto care in Adama and laundry in Hawassa. Existing installations receive the examples once. Deleting a sample removes it from future sessions.

## API chat and shop drafts

Without an API connection, Explore chat runs a local directory search. Try “phone repair in Sebeta” or “plumber near me”. For mobile providers, check the listed coverage or include your area in the query. Local search does not estimate your distance from a provider. Connect an API for conversational answers, follow-ups, Shop assistant and AI drafts.

Open **Profile → AI settings** or **Explore → AI chat → Set up AI**. For a direct provider test choose **Gemini** or **OpenAI compatible**, enter a temporary test key, check the model ID for your account and tap **Test and connect**. The test sends a small request with no directory data. The provider may charge for requests. Keys stay in memory for this session and clear on disconnect, sign-out or restart. Use test keys only on trusted devices. A browser user can inspect network requests.

- The floating **AI chat** button at the bottom right of Explore opens a conversation with your search text. It shrinks to a sparkle icon as you scroll. Try “I need a quiet café in Bole” followed by “Which of those take M-Pesa?” Tap a recommendation to open the actual listing. When connected, sending a message or tapping a suggestion makes an API call. Typing in search and opening chat make no AI calls.
- **Ask about this spot** on a detail page uses the selected listing and review excerpts. **My listings → Shop assistant** adds activity and review counts from the selected owned shop. Switching shops clears the conversation.
- **Draft with AI** is available in **My listings → Add listing → Physical Place / Shop**. Try “Mimi Coffee in Bole, serving espresso and fresh pastries. We accept Telebirr and cash.” Select **Generate draft**, review the proposal, then **Apply draft**. Existing manual entries take priority. Check the hours, payments and map pin before saving. A draft request includes notes and selected form fields. No listing is published automatically.

Explore sends up to 40 visible listings from the current local directory, with short review excerpts. For larger directories it prioritizes recent recommendations and local search results. Chat includes up to six previous exchanges. The app excludes profile details, reviewer names, photos and private shop activity from discovery requests. Your messages, notes, public listing text and reviews may themselves contain personal data. Avoid entering secrets. Connected providers process submitted content under their own terms. Generated text can be wrong. Recommendation cards use only IDs from the supplied visible listings.

### Chat tools and controls

- **Explore** can search beyond the first 40 listings, compare two to four places, read more reviews, and show directions. Tap the pin icon to choose a starting point for nearby search or ask for places near a named shop. Distances are straight-line estimates. Listings without a saved pin are excluded. The AI provider receives distances and whether a start is available. It never receives the selected coordinates.
- **Directions** in chat and a listing’s Location tab share the in-app map. Ask Explore for “Directions from National Museum to Tomoca Coffee” or tap **Choose starting point** to drop a pin. Use **Full screen** above the zoom controls to expand the map. Back, Escape or **Exit full screen** returns to the card. The dashed line shows straight-line distance. **Show route** on the map lets you pick a start if needed, then sends both pins to the public OSRM demo service and draws the driving path with estimated time and distance. If routing fails, the dashed line remains available. **Open in Google Maps** shares the chosen endpoints with Google. For a destination without a saved pin, it uses the shop name and address instead. The OSRM demo is intended for light use and offers no availability guarantee.
- **Shop assistant** can prepare a new shop, suggest changes to the selected shop or draft a reply. Open the suggested action, check and edit the form, then select **Save listing** or **Post reply**. Canceling leaves the directory unchanged. Switching shops clears the conversation.
- Use the pencil to edit and resubmit a question or the circular arrow to retry. Both replace the selected exchange on success using only earlier messages as context. Later messages stay in the chat. Use the trash icon to delete a question and its answer. Deletion affects local chat history only. It does not reverse saved actions or erase data already processed by the API.

Gemini and OpenAI receive function declarations scoped to the current screen. Compatible gateways that reject the tools parameter with HTTP 400 or 422 get a JSON fallback. Each question can trigger up to three batches of five tool calls followed by a final answer. Providers may charge for each API request. Tool results can include listing contacts, review excerpts, distances and local owner activity. All tools run against the app's local directory.

### OpenAI-compatible servers

1. Choose **OpenAI compatible**. Leave **Base URL** at `https://api.openai.com/v1` for OpenAI or enter the trusted server’s full API prefix, such as `https://gateway.example.com/api/v1`. Changing the URL clears the typed key. The app reuses a session key only for the same base URL.
2. Enter the server’s API key. Custom servers that accept unauthenticated calls can use a blank key.
3. Tap **Fetch models** to load `GET {base}/models`. Search for a chat model and select its ID. You can also type an ID directly if the server does not list models. The refresh button reloads the list.
4. Tap **Test and connect**. Chat, shop assistance and drafts use `POST {base}/chat/completions`. The model must follow JSON output instructions. The server receives the supplied key as a bearer token on both requests.

Use HTTPS. For local development, HTTP loopback addresses are accepted if the platform permits them. For web builds, the server must allow CORS for the app origin, GET, POST, OPTIONS and the Authorization and Content-Type headers.

### Legacy Firebase endpoint for demo mode

The standalone demo retains the Firebase HTTPS test option. The Supabase build uses the authenticated Edge Function instead.

The app expects a JSON POST endpoint, such as a Firebase HTTPS `onRequest` function. Return a JSON object directly with a 2xx status. Allow CORS for your web origin, including OPTIONS and the Content-Type header. The client sends no provider key or Firebase identity token to this endpoint. The server should validate inputs and limit usage. Never use client-supplied shop or owner fields as authorization. The app still uses its local directory and has no Firestore connection.

| Request task | Other JSON fields | Example response |
| --- | --- | --- |
| `test` | None | `{"ok":true}` |
| `explore` | `question`, `shops`, `history`, `language`, `addisTime` | `{"answer":"Try Lalibela Cafe in Bole.","shopIds":["lalibela"]}` |
| `shop` or `owner` | Same fields, scoped to one shop | `{"answer":"Two reviews are waiting for replies.","shopIds":[]}` |
| `draft` | `notes`, `existing`, `categories`, `paymentOptions`, `language` | `{"name":"Mimi Coffee","area":"Bole","category":"Coffee","description":"Mimi Coffee serves espresso.","payments":["Cash"]}` |

For chat, the request includes the allowed function declarations in `tools`. Explore also sends `hasStartingPoint`. Firebase can respond with a final answer as above or a request such as `{"toolCalls":[{"name":"search_shops","arguments":{"query":"coffee in Bole"}}]}`. The app validates the calls and sends the original request with cumulative `toolResults` entries containing `name`, `arguments` and `result`. Return a final answer when no more calls are needed or when `tools` is absent. See `lib/assistant_tools.dart` for the nine functions and their arguments.

The draft may include a nine-digit local `phone` supplied in the notes. The client checks categories, payment options and phone numbers. See `lib/assistant_data.dart` for the exact payloads. Tests use simulated HTTP responses, so running them requires no credentials.

## On-device smart search

In **Explore**, try “an outdoor walk”, “a bite to eat” or “coffee in Bole that takes M-Pesa”. The search ranks matching words and related concepts. Known areas, selected categories, payment methods, saved status and “open now” narrow results. Hours use Addis Ababa time. The search needs no key and recognizes several Amharic and Afaan Oromoo category words. Keyword matching remains available while the English model loads.

The bundled model is [MinishLab potion-base-2M](https://huggingface.co/minishlab/potion-base-2M/tree/389b9f64be5aa4ae7a6bc6fe95ef20ce485ae5da), distributed under the [MIT license](assets/Potion-LICENSE.txt). To regenerate the 64-dimensional quantized table and vocabulary with Python 3 and NumPy, run `python3 tool/pack_embeddings.py`. It downloads and checks the pinned files. Flutter builds use the checked-in assets directly.

## Scope

Only explicit demo mode uses simulated accounts, device-local directory data and gallery previews. Do not enter real credentials in demo mode.

In demo mode, places, ratings, hours and contact details are examples. The highland landscape comes from the Kotlin app. The other four images are AI-generated illustrations of categories. They do not document specific venues. Maps use OpenStreetMap raster tiles loaded from `tile.openstreetmap.org`; they need an internet connection and fall back to an empty grid offline. External calls, map tiles and messaging links require compatible apps or a browser.

The bundled Fraunces, Manrope and Noto Sans Ethiopic fonts include their respective licenses in `fonts/`.
