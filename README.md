# AIMaps

An AI-powered road trip planner and travel itinerary builder built with Flutter Web, Firebase, and the Groq LLM API.

**Features**
- Conversational route planning — describe a trip in plain English and get a multi-stop route on the map
- AI itinerary builder — plan multi-day travel itineraries by chatting
- Live navigation with GPS tracking
- Google Places integration for stop details (ratings, hours, photos)
- Voice input via the Web Speech API
- Map layers — satellite, terrain, hybrid, traffic overlay
- Personalised suggestions based on your travel history
- Google Sign-In with per-user trip storage in Firestore
- Accessible UI — screen-reader labels on every interactive control, WCAG AA-compliant color contrast, and live-region announcements for AI chat replies

---

## Architecture

```
Browser (Flutter Web)
  │
  ├── Google Maps JS SDK          ← key lives in web/config.js (gitignored)
  ├── Firebase Auth (Google)      ← public config in lib/firebase_options.dart
  ├── Cloud Firestore             ← user trip history
  └── Firebase Cloud Function     ← callGroq
        │   (auth-gated, Node 20)
        └── Groq API              ← key in Google Secret Manager
```

---

## Prerequisites

| Tool | Version |
|---|---|
| Flutter | ≥ 3.22 |
| Dart | ≥ 3.2 |
| Node.js | 20 LTS |
| Firebase CLI | ≥ 13 (`npm i -g firebase-tools`) |
| A Firebase project | — |
| Google Maps API key | Maps JS, Places (New), Geocoding APIs enabled |
| Groq API key | [console.groq.com](https://console.groq.com) |

---

## 1 · Clone and install dependencies

```bash
git clone https://github.com/<your-username>/ai_maps.git
cd ai_maps

# Flutter dependencies
flutter pub get

# Firebase Cloud Function dependencies
cd functions && npm install && cd ..
```

---

## 2 · Configure the Google Maps API key

The key is loaded at runtime from `web/config.js`, which is gitignored to keep it out of version control.

```bash
cp web/config.js.example web/config.js
```

Edit `web/config.js` and replace the placeholder:

```js
window.MAPS_API_KEY = 'YOUR_GOOGLE_MAPS_API_KEY';
```

> **Restrict the key** in [Google Cloud Console](https://console.cloud.google.com/google/maps-apis/credentials)
> → HTTP referrers → add your hosting domain (e.g. `https://your-project.web.app/*`).
> For local dev, also add `http://localhost:*`.

---

## 3 · Configure Firebase

### 3a — Link the project

```bash
firebase login
firebase use --add          # select your Firebase project
```

### 3b — Fill in Firebase options

`lib/firebase_options.dart` contains public project identifiers (safe to commit — Firebase security is enforced by Auth rules and Firestore rules, not by keeping these values secret).

Either regenerate the file:

```bash
# requires the FlutterFire CLI:  dart pub global activate flutterfire_cli
flutterfire configure
```

Or fill in the values manually from **Firebase Console → Project settings → Your apps → Web app**:

```dart
static const FirebaseOptions web = FirebaseOptions(
  apiKey:            'YOUR_FIREBASE_API_KEY',
  appId:             'YOUR_APP_ID',
  messagingSenderId: 'YOUR_MESSAGING_SENDER_ID',
  projectId:         'YOUR_PROJECT_ID',
  authDomain:        'YOUR_PROJECT.firebaseapp.com',
  storageBucket:     'YOUR_PROJECT.firebasestorage.app',
  measurementId:     'G-XXXXXXXXXX',
);
```

### 3c — Enable Google Sign-In

Firebase Console → Authentication → Sign-in method → Google → Enable.

### 3d — Store the Groq API key in Secret Manager

The Cloud Function reads the key from Google Secret Manager — it never touches the client.

```bash
cd functions
firebase functions:secrets:set GROQ_API_KEY
# paste your Groq key when prompted
cd ..
```

---

## 4 · Run locally

```bash
# Starts the app in Chrome
flutter run -d chrome
```

The app will open at `http://localhost:PORT`. The browser will ask for location permission — click **Allow** so the map centres on your position and the AI uses your GPS as the route start point.

> To test Cloud Functions locally alongside the app:
> ```bash
> firebase emulators:start --only functions
> ```
> Then point `claude_service.dart` at the emulator URL during development.

---

## 5 · Deploy to Firebase / Google Cloud

### 5a — Deploy the Cloud Function

```bash
firebase deploy --only functions
```

This uploads `functions/index.js` and wires the `GROQ_API_KEY` secret automatically.

### 5b — Build the Flutter web app

```bash
flutter build web --release
```

Output goes to `build/web/`.

### 5c — Inject the Maps key into the build

```bash
cp web/config.js build/web/config.js
```

> This step is required every time you rebuild, because `flutter build web` regenerates `build/web/`.

### 5d — Deploy everything

```bash
firebase deploy          # deploys hosting + functions + Firestore rules
```

Your app is live at `https://YOUR_PROJECT.web.app`.

---

## Project structure

```
ai_maps/
├── lib/
│   ├── main.dart                   # entry point, Firebase init
│   ├── firebase_options.dart       # public Firebase config
│   ├── constants.dart              # app-wide constants
│   ├── theme.dart                  # dark theme + colours
│   ├── models/
│   │   ├── itinerary.dart          # Itinerary / Day / Activity
│   │   ├── route_plan.dart         # RoutePlan / Stop models
│   │   └── stop.dart
│   ├── providers/
│   │   ├── auth_provider.dart      # Firebase Auth stream
│   │   ├── itinerary_provider.dart # itinerary chat state
│   │   └── route_provider.dart     # route chat + navigation state
│   ├── screens/
│   │   ├── home_screen.dart        # map + route planner shell
│   │   └── itinerary_screen.dart   # day-by-day itinerary view
│   ├── services/
│   │   ├── auth_service.dart       # Google sign-in / sign-out
│   │   ├── claude_service.dart     # Firebase callable → Groq
│   │   ├── maps_service.dart       # OSRM polyline fetching
│   │   ├── preferences_service.dart# local trip history + tips
│   │   └── route_verification_service.dart  # geocoding stops
│   └── widgets/
│       ├── chat_sheet.dart         # bottom sheet chat UI
│       ├── stop_detail_sheet.dart  # stop info modal
│       └── stop_info_card.dart     # route stop card
├── functions/
│   └── index.js                    # Firebase Cloud Function (Groq proxy)
├── worker/
│   └── index.js                    # Cloudflare Worker (legacy Groq proxy)
├── web/
│   ├── index.html                  # Maps SDK bootstrap + JS helpers
│   ├── config.js.example           # template for the Maps API key
│   └── config.js                   # ← create this locally (gitignored)
├── firestore.rules                 # per-user data isolation rules
├── firebase.json                   # hosting + functions + security headers
├── .env.example                    # template for local env vars
└── .env                            # ← create this locally (gitignored)
```

---

## Environment files

| File | Tracked? | Purpose |
|---|---|---|
| `web/config.js` | No (gitignored) | Google Maps API key for the browser |
| `.env` | No (gitignored) | Local env vars (e.g. `MAPS_API_KEY`) |
| `lib/firebase_options.dart` | Yes | Public Firebase project identifiers |
| `functions/index.js` | Yes | Cloud Function — key read from Secret Manager |

---

## Tech stack

| Layer | Technology |
|---|---|
| Frontend | Flutter Web (Dart) |
| State management | Riverpod |
| Maps | Google Maps Flutter + Maps JS SDK |
| Geocoding | Google Places (New API), Photon, Nominatim |
| Routing polylines | OSRM |
| AI | Groq (`llama-3.3-70b-versatile`) |
| Auth | Firebase Authentication (Google) |
| Database | Cloud Firestore |
| Backend | Firebase Cloud Functions (Node 20) |
| Hosting | Firebase Hosting |
| Secrets | Google Secret Manager |
