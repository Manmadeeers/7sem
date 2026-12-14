# Firebase setup for Shoe Shop

The application code is ready, but it needs a real Firebase project before it
can run with the production repositories.

1. Create a Firebase project with Google Analytics enabled.
2. Register Android package `com.example.shoe_shop`.
3. Enable Email/Password and Google in Authentication.
4. Create Cloud Firestore and Realtime Database.
5. Add the Android SHA-1 and SHA-256 fingerprints from
   `cd android && ./gradlew signingReport` to the Firebase app.
6. Run `flutterfire configure` from this directory.
   Copy `.env.example` to `.env`, replace every placeholder with the generated
   Android values, and pass that file to Flutter at build time.
7. In Remote Config create and publish:
   - `like_enabled` (Boolean, `true`)
   - `promo_block_color` (String, `#0F1626`)
8. Deploy the checked-in rules with
   `firebase deploy --only firestore:rules,database`.

After the first registration, open `users/{uid}` in Firestore and change the
`role` field to `admin` for the account that will manage products. Client code
is intentionally forbidden by the rules from changing this field.

Open the app once online before demonstrating offline mode. Then enable
airplane mode and create, edit, delete, or favorite a product. The catalog
shows whether data is from the cache or has pending writes. Restore the network
and wait for the banner to disappear before checking Firestore Console.

For Messaging, copy the registration identifier from the Profile screen and
use it as the test target in Firebase Messaging. Foreground messages are also
shown as local Android notifications.

Run the configured application with:

```bash
flutter run --dart-define-from-file=.env
```

Build an APK with:

```bash
flutter build apk --debug --dart-define-from-file=.env
```

The local `.env` and `android/app/google-services.json` are ignored by Git.
Firebase Android plugins still require `google-services.json` locally for
Google Sign-In and Messaging, so keep it on the development machine.

The parent repository currently ignores generated `android` directories. If
the work is committed with Git rather than submitted as the complete folder,
force-add the changed Android files:

```bash
git add -f lab_10/android/app/build.gradle.kts
git add -f lab_10/android/settings.gradle.kts
git add -f lab_10/android/app/src/main/AndroidManifest.xml
```
