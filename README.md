# BattleLingual Admin & Staff Portal

Web portal for managing **BattleLingual** Spanish curriculum topics, verifying vocabulary translations with DeepL, approving staff access, and monitoring player backup/restore and device transfer logs.

---

## Project Structure

```text
lib/
├── main.dart
├── firebase_options.dart
├── core/
│   ├── constants/app_colors.dart
│   ├── models/admin_models.dart
│   ├── services/
│   │   ├── admin_portal_service.dart
│   │   └── deepl_service.dart
│   ├── utils/date_formatters.dart
│   └── widgets/                     # Shared low-distraction admin UI components
└── features/
    ├── auth/                        # Google sign-in, first-admin setup, staff access request
    ├── portal/                      # Sidebar, top bar, breadcrumbs, screen navigation shell
    ├── overview/                    # Dashboard summary & recent activity
    ├── curriculum/                  # Topics list, topic words, word editor, bulk JSON import
    ├── staff/                       # Admin-only staff approvals & role/status management
    ├── players/                     # Admin-only player directory & account sync log details
    └── system/                      # Audit trail, JSON export, DeepL relay settings
tool/
└── deepl_relay.dart                 # Local DeepL API relay keeping API keys off client JS
```

---

## Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart `^3.14.2`)
- [Firebase CLI](https://firebase.google.com/docs/cli) (`npm install -g firebase-tools`)
- A DeepL API key (Free or Pro) if you want automated EN → ES translations

---

## 1. Local Development

Open a terminal inside the project folder (`cd C:\Users\xander\BattleLingual_admin`), then install dependencies and run tests:

```cmd
cd C:\Users\xander\BattleLingual_admin
flutter pub get
flutter test
```

Run the admin web app locally in Chrome (from `C:\Users\xander\BattleLingual_admin`):

```cmd
flutter run -d chrome
```

---

## 2. DeepL Translation Relay Setup

To keep your `DEEPL_API_KEY` out of client-side Firebase Hosting JavaScript, the portal calls a relay server (`http://127.0.0.1:8787/translate` by default) implemented in [tool/deepl_relay.dart](tool/deepl_relay.dart).

### Start the Local Relay (Windows)

Free DeepL keys end with `:fx`; Pro keys do not. Use the commands for the terminal you are running:

1. **Command Prompt (`cmd.exe`)** — first `cd` into the project folder, and do not put spaces around `=` or quotes around the key:

   ```cmd
   cd C:\Users\xander\BattleLingual_admin
   set DEEPL_API_KEY=your-deepl-api-key:fx
   dart run tool/deepl_relay.dart
   ```

   *(Optional port override — defaults to `8787`:)*

   ```cmd
   cd C:\Users\xander\BattleLingual_admin
   set PORT=8787
   set DEEPL_API_KEY=your-deepl-api-key:fx
   dart run tool/deepl_relay.dart
   ```

2. **PowerShell**:

   ```powershell
   cd C:\Users\xander\BattleLingual_admin
   $env:DEEPL_API_KEY = "your-deepl-api-key:fx"
   dart run tool/deepl_relay.dart
   ```

   *(Optional port override — defaults to `8787`:)*

   ```powershell
   cd C:\Users\xander\BattleLingual_admin
   $env:PORT = "8787"
   $env:DEEPL_API_KEY = "your-deepl-api-key:fx"
   dart run tool/deepl_relay.dart
   ```

3. You should see:
   ```text
   BattleLingual DeepL Relay listening on http://127.0.0.1:8787 (Key configured: true)
   ```
   You can verify it by opening `http://127.0.0.1:8787/status` in a browser (`{"ok":true,"configured":true,"tier":"free"}`).

### Configure Relay Settings in the Portal

1. Open **DeepL Settings** in the left sidebar (or from **Topics & Words** / **Add Word**).
2. **DeepL Relay Endpoint URL**: Defaults to `http://127.0.0.1:8787/translate`. Change this if you host the relay remotely (e.g., Cloud Run or Firebase Cloud Functions).
3. **Optional DeepL Auth Key Override**: Leave blank if `DEEPL_API_KEY` is already set in the terminal running `tool/deepl_relay.dart`.

---

## 3. Deploying to Firebase Hosting & Firestore

This workspace is configured in [firebase.json](firebase.json) to serve `build/web` and deploy [firestore.rules](firestore.rules) for Firebase project `battlelingual-c655c`.

### Build and Deploy Steps

Run these commands from inside the project folder (`C:\Users\xander\BattleLingual_admin`):

1. Navigate to the project folder and run tests to verify everything passes:

   ```cmd
   cd C:\Users\xander\BattleLingual_admin
   flutter test
   ```

2. Build the production Flutter web bundle into `build/web`:

   ```cmd
   flutter build web
   ```

3. Sign in to Firebase CLI and select the project (if not already selected):

   ```cmd
   firebase login
   firebase use battlelingual-c655c
   ```

4. Deploy Hosting (and Firestore rules if updated):

   ```cmd
   firebase deploy --only hosting --project battlelingual-c655c
   ```

   Or deploy both hosting and Firestore security rules together:

   ```cmd
   firebase deploy --only hosting,firestore:rules --project battlelingual-c655c
   ```

   

### First-Time Firebase Console & Portal Setup

1. In Firebase Console → **Authentication → Sign-in method**, ensure **Google** is enabled.
2. Under **Authentication → Settings → Authorized domains**, ensure `localhost` and your Firebase Hosting domain (`battlelingual-c655c.web.app` / `battlelingual-c655c.firebaseapp.com`) are listed.
3. Open the deployed web admin URL and sign in with Google:
   - If no administrator exists yet, click **Activate First Administrator Account**.
   - Other team members sign in with Google, click **Request Staff Account Access**, and wait for an active Administrator to approve them on the **Staff & Roles** screen.

---

## 4. Bulk JSON Word Import Examples

Open **Topics & Words** → select a topic → click **Import JSON**.

### Field Reference

| Field | Required for Drafts | Required for Approve | Description |
| --- | --- | --- | --- |
| `english` | Yes | Yes | English vocabulary word |
| `exampleEnglish` | Yes | Yes | Sample English sentence |
| `spanish` | No | Yes | Spanish translation (auto-filled by DeepL if omitted) |
| `exampleSpanish` | No | Yes | Sample Spanish sentence (auto-filled by DeepL if omitted) |
| `phonetic` | No | Yes | Pronunciation guide (e.g. `mohn-TAH-nyah`) |
| `partOfSpeech` | No | Yes *(defaults to `"Noun"`)* | `Noun`, `Verb`, `Adjective`, `Greeting`, `Number`, `Phrase`, `Interjection`, `Adverb` |
| `deeplVerified` | No | No | Optional boolean (`true` set automatically when translated via DeepL) |

> **Notes:**
> - Duplicate English or Spanish entries already in the target topic are skipped automatically.
> - A topic needs at least **4 approved, complete words** before it can be published live to the mobile app.
> - Importing approved words into an already **LIVE** topic automatically increments its version and pushes the update to online players.

### Example 1: Complete JSON Array (Ready for `Import & Approve`)

```json
[
  {
    "english": "Mountain",
    "exampleEnglish": "The mountain trail leads to the ancient castle.",
    "spanish": "Montaña",
    "exampleSpanish": "El sendero de la montaña lleva al castillo antiguo.",
    "phonetic": "mohn-TAH-nyah",
    "partOfSpeech": "Noun"
  },
  {
    "english": "River",
    "exampleEnglish": "Fresh water flows through the silver river.",
    "spanish": "Río",
    "exampleSpanish": "El agua fresca fluye por el río plateado.",
    "phonetic": "REE-oh",
    "partOfSpeech": "Noun"
  }
]
```

### Example 2: English-Only Array (Use `Fill Missing ES (DeepL)` or `Import as Drafts`)

Paste this format when you want the local DeepL relay to translate `spanish` and `exampleSpanish` for you before approving:

```json
[
  {
    "english": "Forest",
    "exampleEnglish": "The enchanted forest glows at dawn.",
    "phonetic": "BOHS-keh",
    "partOfSpeech": "Noun"
  },
  {
    "english": "Shield",
    "exampleEnglish": "Hold your wooden shield steady.",
    "phonetic": "ehs-KOO-doh",
    "partOfSpeech": "Noun"
  }
]
```

Then click **Fill Missing ES (DeepL)** to populate the Spanish fields and set `"deeplVerified": true`, review the result, and click **Import & Approve**.

### Example 3: Topic Object Format (`"words": [...]`)

You can also paste a single topic object or an export bundle matching the target topic's `id`:

```json
{
  "id": "animals",
  "words": [
    {
      "english": "Eagle",
      "exampleEnglish": "An eagle soars high above the valley.",
      "spanish": "Águila",
      "exampleSpanish": "Un águila vuela alto sobre el valle.",
      "phonetic": "AH-gee-lah",
      "partOfSpeech": "Noun"
    }
  ]
}
```
