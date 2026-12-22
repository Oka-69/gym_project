# Coach AI demo

The app currently calls Gemini directly for a personal demo; no backend is
included or deployed.

1. Create a Gemini API key in [Google AI Studio](https://aistudio.google.com/apikey).
2. Copy `local_ai.example.json` to `local_ai.json` and replace the placeholder
   with your key. `local_ai.json` is ignored by Git.
3. Run this from the project root:

   ```powershell
   flutter run --dart-define-from-file=local_ai.json
   ```

The key is embedded in the built app and can be extracted. Don't publish or
share that build. Set an API usage limit to reduce unexpected charges.
