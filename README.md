# Asisten Latihan

Running coach demo for two talks: *Building Secure Generative UI in Flutter
with Gemini and A2UI* (DevFest Surabaya 2026) and *AI Wrote the App. Who's
Testing It?* (SurabayaDev). Flutter + Firebase AI Logic (Gemini Developer
API) + `genui`.

One app, two versions, switchable live:

| | Sebelum Secure | Sesudah Secure |
|---|---|---|
| Catalog | `lib/genui/catalog_before.dart`: free numbers, `RaceBanner.url`, `ActionButton` | `lib/genui/catalog_after.dart`: IDs only, no url, no free actions |
| Limits | none | `lib/safety/plan_validator.dart` |
| Community notes | raw in the prompt | `TextSanitizer` + `<community_data>` |
| UI actions | run straight away | handled by the app, native screens |
| App Check | off | on, limited-use tokens |

```bash
git diff v1-before-secure v2-after-secure -- lib/genui lib/safety
```

## Switching versions

Priority: **demo panel > Remote Config `secure_mode` > `--dart-define=MODE`**.

- Demo panel: tap the title "Asisten Latihan" 5 times.
- Remote Config: `genui_enabled` (kill switch), `secure_mode`, `gemini_model`
  (empty = `gemini-3.5-flash-lite`). Real-time updates are on.
- Build: `--dart-define=MODE=before` or `--dart-define=MODE=after`.

## Run

```bash
flutter run -d chrome
flutter build web --release
flutter build apk --debug --dart-define=MODE=after
```

Build-time values (never commit them):

| dart-define | Used for |
|---|---|
| `MODE` | `before` (default) or `after` |
| `RECAPTCHA_ENTERPRISE_SITE_KEY` | App Check on web. Without it, web uses the debug provider |
| `APP_CHECK_DEBUG_TOKEN` | Debug token for laptop, emulator or CI. Register it in *App Check > Apps > Manage debug tokens* |
| `TEXT_SCALE` | e.g. `2` to check layouts at 200% text |

In the secure version the request fails (and the app shows the built-in
program) until App Check can get a token: register the debug token, or pass
the reCAPTCHA Enterprise site key.

## Tests

```bash
flutter analyze
flutter test
```

Layout tests pump every screen at 360x800, 412x915, 820x1180 and 1440x900,
dark and light, at 100% and 200% text.

Training numbers are demo estimates, not coaching or medical advice.
