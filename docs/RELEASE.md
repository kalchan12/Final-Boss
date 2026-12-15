# Final Boss — Release & Deployment Checklist

This guide covers building the signed Android APK for **Final Boss** (`com.finalboss.app`) and backing up your release signing key.

## 1. Generate the Android Release Keystore (one-time)

Run this in a terminal (outside or inside `android/app/` — **never** commit `.jks` files):

```bash
keytool -genkey -v \
  -keystore android/app/upload-keystore.jks \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias finalboss
```

Then copy the example signing file and fill in your real passwords:

```bash
cp android/key.properties.example android/key.properties
```

Edit `android/key.properties`:
```properties
storePassword=<your-store-password>
keyPassword=<your-key-password>
keyAlias=finalboss
storeFile=upload-keystore.jks
```

## 2. Keystore Backup Instructions (CRITICAL)

If you lose `upload-keystore.jks` or its passwords, Android will **reject future APK updates** on the students' phones (you would have to uninstall and reinstall from scratch).

Immediately back up ALL THREE of these items to **two separate safe places** (for example, a password manager vault AND an encrypted USB/cloud drive):
1. `android/app/upload-keystore.jks`
2. `storePassword` & `keyPassword`
3. `keyAlias` (`finalboss`)

Verify `.gitignore` keeps `*.jks`, `*.keystore`, and `android/key.properties` untracked before running `git status`.

## 3. Supabase Backend Setup (Code-Only Migrations Ready)

When your Supabase project is ready:
1. Run `supabase/migrations/0001_init.sql` through `0026_cross_role_polish_and_avatars.sql` in strict order.
2. Deploy the `supabase/functions/create-student/index.ts` and `supabase/functions/manage-student/index.ts` Edge Functions.
3. Keep Email sign-up enabled in **Supabase Auth -> Providers -> Email** for multi-role registration (`RegisterScreen`), and insert at least one mentor invite code hash into `public.mentor_invite_codes` in the SQL Editor before registering a mentor:
   ```sql
   insert into public.mentor_invite_codes (code_hash, label)
   values (encode(digest('YOUR-SECRET-MENTOR-CODE', 'sha256'), 'hex'), 'Primary Mentor');
   ```
4. Run `supabase/tests/0001_phase1_rls_and_rpcs_test.sql`, `0002_phase3_and_phase4_rls_test.sql`, `0003_phase8_mentor_controls_test.sql`, `0004_student_registration_test.sql`, `0005_multi_role_registration_test.sql`, and `0006_cross_role_integration_test.sql` to verify RLS and server rules.

## 4. Build the Signed Release APK

```bash
flutter analyze
flutter test
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
```

The signed APK is output to:
`build/app/outputs/flutter-apk/app-release.apk`

## 5. Low-End Phone Profile Check

Plug in a low-end Android phone over USB (`adb devices`) and verify frame pacing and memory before distributing:

```bash
flutter run --profile \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
```

## 6. How to Remove Device Admin Uninstall Protection (Parent Instructions)

While Study Lock is active, Android prevents accidental uninstallation if **Device Admin** was turned on during parent setup (`SECURITY.md` section 9):
1. **Recommended:** Open **Final Boss -> Profile -> Game Lock Setup**, enter the **Parent PIN**, and turn off Study Lock (this automatically turns off Device Admin protection).
2. **Android Settings fallback:** Open **Android Settings -> Security (or Apps -> Special app access) -> Device admin apps -> Final Boss Study Lock Protection -> Deactivate**, then uninstall normally.

