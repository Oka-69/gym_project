# Local Supabase setup

Supabase startup and the auth gate use the project's public URL and publishable
key by default, so a normal `flutter run` shows the login screen. You can
override them with `local_supabase.json` when needed; that file is ignored by
Git.

Run the app from the repository root:

```powershell
flutter run
```

The publishable key is intended for client apps. Never place a Supabase
`secret` or `service_role` key in this file or in the Flutter app.

## Enable Coach AI

The app calls the `coach-ai` Edge Function using the signed-in user's session.
The function calls Gemini; its API key stays in Supabase secrets.

1. The Supabase project already has the `GEMINI_API_KEY` secret. Do not put
   that key in Flutter or commit it.
2. Open PowerShell in the repository root and run:

   ```powershell
   $env:Path = "C:\Program Files\nodejs;$env:Path"
   npx.cmd --yes supabase --version
   npx.cmd --yes supabase login
   npx.cmd --yes supabase secrets list --remote=oxgkahynfndgcnucapeq
   npx.cmd --yes supabase functions deploy coach-ai --remote=oxgkahynfndgcnucapeq --use-api
   npx.cmd --yes supabase functions list --remote=oxgkahynfndgcnucapeq
   ```

   Sign in when the browser opens. Confirm `GEMINI_API_KEY` appears in the
   secret names before deployment; the command does not print its value.
   `--use-api` bundles the function without requiring Docker.
3. Run the app and open Coach AI:

   ```powershell
   flutter run
   ```
