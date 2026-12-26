# Coach AI backend

The Flutter app sends chat messages and up to 19 previous turns (12,000
characters total) to the Supabase `coach-ai` Edge Function. The function maps
user turns to Gemini's `user` role and Coach AI turns to `model`.

The Gemini API key belongs only in the Supabase project's Edge Function
secrets as `GEMINI_API_KEY`. Never pass it to Flutter with a `dart-define` or
store it in an app configuration file.

Deploy function changes from the project root:

```powershell
npx.cmd --yes supabase functions deploy coach-ai --remote=YOUR_PROJECT_REF --use-api
```

Run the app normally with `flutter run`; the Supabase URL and publishable key
come from `lib/config/supabase_config.dart` unless overridden with the ignored
`local_supabase.json` file.
