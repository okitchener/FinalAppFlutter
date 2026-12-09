# Project Pothos - Flutter Fitness & Diet Tracker

A Flutter application for tracking diet and workouts with local persistence.

## 🚀 Quick Start

```bash
cd project_pothos
flutter pub get
flutter run
```

### Web accounts

Web accounts use Supabase Authentication for email/password and Google
sign-in. Profile details are stored in Supabase Postgres under the signed-in
user's ID. Food and workout logs remain in browser-local storage, shared by
anyone using that browser; they are not synced or separated by account.
Existing local profiles are not uploaded automatically.
On the web, **Create Profile** starts email/password account registration.
After signing in, use the Profile tab to enter fitness details. To keep a
profile only on this device, choose **Create local profile instead** on the
Profile tab. Passwords are handled by Supabase Authentication, not the
profile table.

Before using accounts:

1. Create a project in the [Supabase dashboard](https://supabase.com/dashboard).
   In its SQL Editor, run `supabase/profiles.sql` once. It creates the profile
   table, owner-only row-level security policies, and realtime publication.
2. Enable email authentication. When email confirmation is enabled, new users
   must follow the confirmation email before signing in. Configure the Auth
   Site URL and allowed redirect URLs for your app, such as
   `http://localhost:5173/` for local testing.
3. For Google sign-in, configure the Google provider in Supabase and set up a
   Google OAuth web client with the Supabase callback URL. See the
   [Supabase Google sign-in guide](https://supabase.com/docs/guides/auth/social-login/auth-google).
4. Copy the project URL and **publishable** (or legacy **anon**) key from the
   Supabase dashboard, then run:

   ```powershell
   flutter run -d chrome --web-hostname localhost --web-port 5173 `
     --dart-define=SUPABASE_URL=YOUR_PROJECT_URL `
     --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_KEY
   ```

   Use `-d edge` instead of `-d chrome` if Edge is your available browser.

Use only a publishable or legacy anon key in the app; never use a secret or
service-role key. Client keys are visible in the built app, so the SQL
row-level security policies are essential. Complete the Profile tab to save
profile details. This integration is for web only; native builds continue to
use their existing local behavior.

### Food search on Windows

Food search uses [USDA FoodData Central](https://fdc.nal.usda.gov/) and works
with its public `DEMO_KEY` by default. The demo key is limited to 30 requests
per hour and 50 per day per IP address. For higher limits, get a
[free API key](https://fdc.nal.usda.gov/api-key-signup/) and pass it to Flutter:

```powershell
flutter run -d windows --dart-define=USDA_API_KEY=YOUR_API_KEY
```

Personal API keys are embedded in the app and are not secret in a distributed
build. Use a backend to protect them in production; do not commit real keys.
Food and calories can still be entered manually if search is unavailable.
Search results show calories per 100 g or 100 mL, not necessarily per serving.

Food data source: U.S. Department of Agriculture, Agricultural Research
Service, [FoodData Central](https://fdc.nal.usda.gov/).

### Exercise search

Exercise suggestions use the public [ExerciseAPI](https://exercise-api.com/)
catalog, which requires no API key. The catalog is loaded once per app session
and searched locally; its anonymous limit is 100 requests per day per IP.
Exercise data is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
Workout names can still be entered manually if suggestions are unavailable.

### Diet and workout logs

Use the Diet and Workout tabs to enter and delete logs, including entries for
previous dates. Logs are saved locally with shared preferences, without an
account or Supabase setup. If the web app cannot initialize Supabase,
choose **Continue without an account**. On the web logs remain in the current browser;
clearing its site data removes them. Logs are shared by users of that browser
or device and do not sync across devices.
