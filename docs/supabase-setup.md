# Local Supabase setup

Supabase startup and the auth gate use the project's URL and publishable key
from `lib/config/supabase_config.dart` by default, so a normal `flutter run`
uses that project. You can override them with the ignored `local_supabase.json`
file by running `flutter run --dart-define-from-file=local_supabase.json`.

Run the app from the repository root:

```powershell
flutter run
```

The publishable key is intended for client apps. Never place a Supabase
`secret` or `service_role` key in this file or in the Flutter app.

## Enable Coach AI

The app calls the `coach-ai` Edge Function using the signed-in user's session.
The function calls Gemini; its API key stays in Supabase secrets.

1. In the target Supabase project, add `GEMINI_API_KEY` under
   **Edge Functions → Secrets**. Never put this key in Flutter or commit it.
2. Open PowerShell in the repository root and run:

   ```powershell
   npx.cmd --yes supabase login
   npx.cmd --yes supabase secrets list --remote=YOUR_PROJECT_REF
   npx.cmd --yes supabase functions deploy coach-ai --remote=YOUR_PROJECT_REF --use-api
   ```

   Confirm `GEMINI_API_KEY` appears in the secret names before deployment.
   The command lists names, not values. `--use-api` bundles the function
   without requiring Docker.
3. Run the app and open Coach AI:

   ```powershell
   flutter run
   ```
