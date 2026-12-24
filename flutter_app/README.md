# Ethio-spots

A Flutter guide to places and service providers in Ethiopia. The Flutter project lives alongside the original Kotlin Android project and uses its own application ID.

## Supabase setup

The web app uses Supabase Auth, Postgres and the Data API. Start with an empty project or inspect existing objects before applying the migrations in [supabase/migrations](../supabase/migrations). Run these commands from the repository root with an authenticated Supabase CLI.

```sh
supabase link --project-ref txwjghrwbxeruhimkxcg
supabase db push --dry-run
supabase db push
```

Enable Email in Authentication. Set the site URL to the deployed Pages URL, including the repository subpath and trailing slash. Allow that exact URL, its `?recovery=1` variant and the development equivalents `http://localhost:3999/` and `http://localhost:3999/?recovery=1`. Email confirmations and password reset links use PKCE. Open them in the browser that started the request.

Flutter and GitHub Pages use the public client settings for project `txwjghrwbxeruhimkxcg` in [supabase_auth.dart](lib/supabase_auth.dart) by default. To target another project, set both `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` as repository Actions variables or pass both as Flutter `--dart-define` options. The web build offers Google sign-in by default. Set `SUPABASE_GOOGLE_ENABLED=false` to hide it. AI starts disabled in the database. The deployment workflow stops before publishing if only one override is supplied. All Flutter build variables are public. Keep database passwords, access tokens, service-role keys and AI keys out of the web build and repository.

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
- Talks are private to the customer who started them and the owner of the listing. Only those two accounts can read a thread or send messages; the policies live in [the talks migration](../supabase/migrations/20261224000100_ethio_talks.sql). Realtime subscriptions run under the same policies, so only those two accounts receive live updates.

### AI configuration for the project administrator

Manage models and routing in Supabase. Customers and listing owners have no provider settings. The Flutter app uses the authenticated `ethio-ai` Edge Function for every AI feature.

1. After installing the directory and quota migrations, run [the multi-provider migration](../supabase/migrations/20261114000400_ethio_ai_providers.sql) in the [SQL Editor](https://supabase.com/dashboard/project/txwjghrwbxeruhimkxcg/sql/new). This works for both a new AI setup and an upgrade from the original settings. The original provider keeps its enabled state, model, base URL and `ethio_ai_key` secret.
2. Deploy or replace [index.ts](../supabase/functions/ethio-ai/index.ts) as `ethio-ai` in [Edge Functions](https://supabase.com/dashboard/project/txwjghrwbxeruhimkxcg/functions). Turn off legacy JWT verification for this function. The function checks the caller with Supabase Auth and rejects invalid or anonymous sessions. The SQL and function must be updated together because the configuration RPC now takes a task. From the repository root you can also run `supabase functions deploy ethio-ai --project-ref txwjghrwbxeruhimkxcg`.
3. Add one secret per API key in [Vault](https://supabase.com/dashboard/project/txwjghrwbxeruhimkxcg/integrations/vault/secrets). Use `ethio_ai_key` for the original row and names like `ethio_ai_key_gemini` or `ethio_ai_key_openai_2` for additional keys. Reserve this prefix for AI credentials. Enter the value only in Vault.
4. In the [Table Editor](https://supabase.com/dashboard/project/txwjghrwbxeruhimkxcg/editor), edit or insert rows in `public.ethio_ai_settings`. Leave the ID automatic. Optionally run [the examples](../supabase/ai-provider-examples.sql) once to add four disabled rows. Choose valid model IDs for your accounts before enabling rows.
5. Sign in and send a message in Explore or use Shop assistant. The Edge Function reads the rows on every request. Changes require no app rebuild. Directory search results alone do not confirm model access.

| Column | What to enter |
| --- | --- |
| `provider` | `openai` for OpenAI-compatible Chat Completions, `gemini` for Google Gemini, or `anthropic` for Claude |
| `secret_name` | The matching Vault name. Additional names must start with `ethio_ai_key_` followed by letters, digits, underscores or hyphens. |
| `model` | The provider's model ID. Use the bare Gemini model ID without `models/`. Choose a model that can follow JSON instructions. |
| `base_url` | For `openai`, use the trusted HTTPS API prefix, such as `https://api.openai.com/v1`, `https://api.groq.com/openai/v1` or `https://openrouter.ai/api/v1`. The function adds `/chat/completions`. Gemini and Claude always use their official hosts and ignore this column. |
| `task` | `explore` for discovery chat, `shop` for listing questions, `owner` for Shop assistant, or `all` for a shared default |
| `priority` | Lower numbers run first within a task. Ties use the lowest ID. |
| `enabled` | Only enabled rows with a matching Vault secret are eligible. Disable a row before changing its endpoint or key. |

**How fallback works**

Task-specific rows come before `all` rows, even when a shared row has a lower priority number. For example, an `explore` Gemini row with priority 10 and an `all` OpenAI row with priority 100 use Gemini for discovery and OpenAI for other tasks. A second Gemini key can use another `explore` row with priority 20.

Up to three matching rows can be tried per request. Network failures, timeouts, HTTP 408, 429 and 5xx responses allow another attempt. A rejected request, bad credentials or invalid output stops that request. A fallback can send the same prompt, listing excerpts and tool results to another provider. Enable only destinations trusted with that data. For strict separation use only task-specific rows and disable shared rows. Keys go only to their configured endpoints. Never put a key in a URL, SQL history or the Flutter app.

The shared limit is 60 model attempts per signed-in account per UTC day, including fallback attempts and tool rounds. Set spending limits with each provider. Disabling all rows leaves Explore directory search available. Run [the permission and routing test](../supabase/tests/ai_settings.sql) only on a disposable local Supabase database with no provider keys.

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

- **Open browsing** starts directly in Explore. Guests can browse places and services, read reviews, save bookmarks and use maps without signing in or choosing a customer/business role. One account can both discover places and manage listings. Sign-in is requested only when you open AI chat or Shop assistant, start or open a talk with a shop or service, create or manage listings in **My listings**, or post a comment and rating.
- **Explore** searches names, areas, service coverage, categories, descriptions and menu items, with category suggestions as you type. Sort by nearest, highest rated or saved only. The bottom bar and the menu in the Explore header share five tabs — Explore, Talks, Saved, My listings and Profile. The menu also shows talk, saved and managed listing counts, language, dark mode, app information and sign out. Open a place for its landmark, hours with an open/closed indicator, accepted payments, Telegram/WhatsApp/Call shortcuts for the contact details that are saved, an inline review form with rating breakdown, and a Location tab with an interactive OpenStreetMap map pinned to the spot, its coordinates, directions and copy address.
- **Talks** collects the conversations you started with shops and services. Tap the floating **Talk** button on a listing to open a Telegram-style chat: bubbles, day separators and a message box. The conversation appears in **Talks** right away, and tapping **Talk** on the same listing reopens it. Listing owners see customer conversations for their own listings in the same tab, titled with the customer name, and reply there. In cloud mode new messages and conversations appear live through Supabase Realtime, with a background check as a fallback; demo mode keeps talks on this device under `talks.v1`.
- **Saved** is the collection of bookmarked spots, two columns wide on large screens, with per-category actions (Get Directions, Book a Guide, View Exhibition) and details.
- **My location** is the crosshair below the zoom buttons. It requests a single device position when tapped. In the shop picker, check the position before saving it as the shop’s pin. In Location it sets a temporary starting point. Choosing a starting point leaves the shop pin unchanged. Web location requires HTTPS or localhost. You can also tap or drag the picker if location access is unavailable.
- **Missing shop pins** show a map overview without a destination marker. Owners can use **Set shop pin** in the Location tab. The app restores known sample locations for matching older records. A pin explicitly saved at the default map center is now kept.
- **My listings** (መዝገቦቼ / Galmeewwan koo) shows the places and services you manage. Search by name, area or category and filter by visibility or missing map pins. **Visible in Explore** controls public search and chat results. Use **Edit** to update a listing. The three-dot menu lets you preview a listing, manage its pin where applicable, read reviews, open Shop assistant or delete the listing and its local reviews, bookmark and view count.
- **Add listing** walks through the listing one step at a time for both **Physical Place / Shop** and **Service Provider**, with a completion progress bar above the form and **Back**, **Next** and **Save listing** controls. The steps start with the listing type and name, then category, description and photo, then the type-specific details (location, menu and hours for places; service mode, coverage and pricing for providers), and finally contact and payment details. Mobile-only services skip the location step. Fields are validated before moving to the next step, and **Save listing** validates every step before publishing. Places have a location, hours and optional fixed-price menu items. Services require a contact phone. Choose on-site, mobile or both, set fixed, range or starting prices in Birr and mark on-call availability if applicable. Enter comma-separated coverage areas for mobile visits. Mobile-only listings show these areas and a call button in Location.
- **Reviews** shows feedback for your listings. The badge counts unanswered reviews. Choose a listing and filter by unanswered reviews, photos or star range to find a review and reply. **Activity** summarizes views, bookmarks and review scores for your listings. Select a listing there to see its reviews.
- **Profile** sets a display name, theme and navigation language. English, Amharic and Afaan Oromoo are available for navigation, onboarding, My listings and the listing editor. Sample listings and some secondary screens still use English.

For an isolated demo, run `flutter run -d chrome --dart-define=DEMO_MODE=true` without Supabase defines. Demo data stays in the existing `directory.v1` preferences. Listings without a type load as places. The **Services** chip shows demo providers for phone repair in Sebeta, plumbing in Bole, auto care in Adama and laundry in Hawassa. Existing installations receive the examples once. Deleting a sample removes it from future sessions.

## API chat and Shop assistant

Explore chat falls back to directory search when the AI service is unavailable. Try “phone repair in Sebeta” or “plumber near me”. For mobile providers, check the listed coverage or include your area in the query. Local search does not estimate your distance from a provider. Conversational replies and Shop assistant require the server function and a signed-in account. Guests without an account can browse listings and reviews freely; guests online can bookmark and vote helpful locally on their device.

- The floating **AI chat** button at the bottom right of Explore opens a conversation with your search text. It shrinks to a sparkle icon as you scroll. Try “I need a quiet café in Bole” followed by “Which of those take M-Pesa?” Tap a recommendation to open the actual listing. When connected, sending a message or tapping a suggestion makes an API call. Typing in search and opening chat make no AI calls.
- **My listings → Shop assistant** uses the selected owned shop and adds activity and review counts. Switching shops starts a fresh conversation; earlier chats stay in history.

Explore sends up to 40 visible listings from the current local directory, with short review excerpts. For larger directories it prioritizes recent recommendations and local search results. Chat includes up to six previous exchanges. The app excludes profile details, reviewer names, photos and private shop activity from discovery requests. Your messages, notes, public listing text and reviews may themselves contain personal data. Avoid entering secrets. Connected providers process submitted content under their own terms. Generated text can be wrong. Recommendation cards use only IDs from the supplied visible listings.

### Chat tools and controls

- **Explore** can search beyond the first 40 listings, compare two to four places, read more reviews, and show directions. Tap the pin icon to choose a starting point for nearby search or ask for places near a named shop. Distances are straight-line estimates. Listings without a saved pin are excluded. The AI provider receives distances and whether a start is available. It never receives the selected coordinates.
- **Directions** in chat and a listing’s Location tab share the in-app map. Ask Explore for “Directions from National Museum to Tomoca Coffee” or tap **Choose starting point** to drop a pin. Use **Full screen** above the zoom controls to expand the map. Back, Escape or **Exit full screen** returns to the card. The dashed line shows straight-line distance. **Show route** on the map lets you pick a start if needed, then sends both pins to the public OSRM demo service and draws the driving path with estimated time and distance. If routing fails, the dashed line remains available. **Open in Google Maps** shares the chosen endpoints with Google. For a destination without a saved pin, it uses the shop name and address instead. The OSRM demo is intended for light use and offers no availability guarantee.
- **Ask the shop** lets the AI draft a short message for a listing that has Telegram, WhatsApp or phone contact saved. Try “Ask Bole Sook if they have baby formula”. The chat shows the draft with a button for each saved channel. Telegram and WhatsApp open with the question already typed in; you press send there. The app never sends or calls for you. Use the pencil to change the wording or the copy icon to paste it elsewhere. Drafts stay in chat history.
- **Shop assistant** can prepare a new shop, suggest changes to the selected shop or draft a reply. Open the suggested action, check and edit the form, then select **Save listing** or **Post reply**. Canceling leaves the directory unchanged. Switching shops starts a fresh conversation and keeps earlier ones in history.
- Edit, retry and delete controls sit directly under your own message: the pencil edits and resubmits a question, the circular arrow retries, and the trash icon deletes the question and answer. Edit and retry replace the selected exchange on success using only earlier messages as context. Later messages stay in the chat. Deletion affects local chat history only. It does not reverse saved actions or erase data already processed by the API.
- Chats are saved on this device and restored when you return. **Chat history** in the chat header lists saved conversations for the current context — Explore, a specific listing, or the owner’s selected shop. Tap a conversation to reopen it or use its trash icon to delete it. **New chat** starts a fresh conversation while keeping earlier ones. The device keeps up to 20 conversations with up to 50 exchanges each. Connected accounts keep separate history per account. Clearing site data removes saved chats.

The Edge Function describes the available tools to the model and requests JSON responses. Each question can trigger up to three batches of five tool calls followed by a final answer. Providers may charge for each API request. Tool results can include listing contacts, review excerpts, distances and owner activity. All tools run against the signed-in user’s loaded directory.

## Talks

Talks are in-app conversations between a customer and a listing owner. Cloud mode stores them in `public.ethio_talks` and `public.ethio_talk_messages`, created by [20261224000100_ethio_talks.sql](../supabase/migrations/20261224000100_ethio_talks.sql). Apply it with `supabase db push` or the SQL Editor before using talks online. Until it is applied, the Talks tab shows a load error with a Retry button and starting a talk reports a connection problem; the rest of the directory keeps working. Run [the realtime migration](../supabase/migrations/20261224000200_ethio_talks_realtime.sql) in the [SQL Editor](https://supabase.com/dashboard/project/txwjghrwbxeruhimkxcg/sql/new) as well to add both tables to the `supabase_realtime` publication. With it, new messages and conversations appear in open chats and the Talks tab immediately. Without it, the app still works but only refreshes on the fallback check, when opening a chat or with the Talks refresh button.

Each listing and customer pair shares one thread. The talk row keeps the listing and customer names captured when it started, so the inbox still reads correctly if a listing is renamed or removed. Messages are limited to 2000 characters. In cloud mode live updates use Supabase Realtime while the app is open; an open chat also checks for new messages every 10 seconds as a fallback. There are no push notifications when the app is closed. In demo mode talks are saved on the device in `talks.v1` and removed on sign out.

## On-device smart search

In **Explore**, try “an outdoor walk”, “a bite to eat” or “coffee in Bole that takes M-Pesa”. The search ranks matching words and related concepts. Known areas, selected categories, payment methods, saved status and “open now” narrow results. Hours use Addis Ababa time. The search needs no key and recognizes several Amharic and Afaan Oromoo category words. Keyword matching remains available while the English model loads.

The bundled model is [MinishLab potion-base-2M](https://huggingface.co/minishlab/potion-base-2M/tree/389b9f64be5aa4ae7a6bc6fe95ef20ce485ae5da), distributed under the [MIT license](assets/Potion-LICENSE.txt). To regenerate the 64-dimensional quantized table and vocabulary with Python 3 and NumPy, run `python3 tool/pack_embeddings.py`. It downloads and checks the pinned files. Flutter builds use the checked-in assets directly.

## Scope

Only explicit demo mode uses simulated accounts, device-local directory data and gallery previews. Do not enter real credentials in demo mode.

In demo mode, places, ratings, hours and contact details are examples. The highland landscape comes from the Kotlin app. The other four images are AI-generated illustrations of categories. They do not document specific venues. Maps use OpenStreetMap raster tiles loaded from `tile.openstreetmap.org`; they need an internet connection and fall back to an empty grid offline. External calls, map tiles and messaging links require compatible apps or a browser.

The bundled Fraunces, Manrope and Noto Sans Ethiopic fonts include their respective licenses in `fonts/`.
