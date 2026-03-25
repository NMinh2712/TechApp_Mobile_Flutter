# PRM Admin Commerce

Flutter and Dart e-commerce admin application using MVVM, repository pattern, Firebase-first data access and SQLite offline support.

## Implemented Modules

1. Products CRUD + image handling + CSV/JSON import/export
2. Orders CRUD + status flow + filtering + CSV/JSON export
3. Users CRUD + geolocation + map preview
4. Analytics + stock alerts + theme switching + dashboard metrics

## Architecture

- Flutter stable with null safety
- Provider + ChangeNotifier view models
- MVVM with repository interfaces for products, orders and users
- Separate Firebase and SQLite repositories with a switching repository layer
- Firebase initialization with graceful fallback to SQLite-only offline mode
- Navigator 2.0 router with named route paths

## Main Features

- Dashboard cards for product, order, user and stock metrics
- Dashboard backend validation card for Firestore CRUD and Storage smoke tests
- Product management with search, low-stock filter, pagination and multi-image support
- Order management with status flow from Pending to Delivered
- User management with map preview for latitude and longitude
- Analytics screen with sales chart, top products and stock alerts
- Local notifications for low stock
- Light and dark theme switching persisted with SharedPreferences

## Firebase Notes

The app intentionally runs without authentication. Firebase initialization is attempted at startup. If Firebase has not been configured for the current platform, the app automatically falls back to SQLite mode and remains fully usable offline.

Firebase is now configured against project `cinema-ea56c` with generated options in `lib/firebase_options.dart`.

Generated platform files:

- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`
- `macos/Runner/GoogleService-Info.plist`

Rules and Firebase config files in the repo:

- `firebase.json`
- `firestore.rules`
- `storage.rules`

If you change the Firebase project later, rerun `flutterfire configure` and refresh the Apple plist files.

## Backend Validation

The repository includes automated backend smoke checks for:

- Firestore CRUD for products, orders and users
- Firebase Storage upload, download URL resolution and delete

Available validation entry points:

- In-app dashboard action: `Run validation`
- Standalone smoke runner: `flutter run -d chrome -t lib/firebase_smoke_main.dart`
- Browser smoke test: `flutter test test/firebase_crud_smoke_web_test.dart --platform chrome`

## Firebase Rules Deployment

This project currently has no authentication by design. The bundled Firebase rules allow access only to the collections and storage paths used by the admin app:

- Firestore: `products`, `orders`, `users`
- Storage: `products/**`, `smoke-tests/**`

Deploy rules with:

1. `firebase deploy --only firestore:rules`
2. `firebase deploy --only storage`

These rules are suitable for development and admin-only usage without auth, but they are not sufficient for a public production deployment.

## Important Packages

- firebase_core
- cloud_firestore
- firebase_storage
- firebase_messaging
- sqflite
- provider
- flutter_local_notifications
- flutter_map
- fl_chart
- file_picker

## Run

1. Install dependencies with `flutter pub get`
2. Firebase is already configured for Android, iOS, macOS and Windows/Web options
3. Run the app with `flutter run`

## Reset Password Email Service

The forgot-password flow stores and validates reset codes locally in SQLite, but actual email delivery should be handled by the small Node service in `reset_mail_api/`.

1. Copy `reset_mail_api/.env.example` to `reset_mail_api/.env`
2. Set `MAIL_USER` to the Gmail address that will send reset emails
3. Set `MAIL_APP_PASSWORD` to the Gmail app password for that account
4. Optionally set `MAIL_FROM` if you want a custom sender label
5. Start the service with `npm install` then `npm start` inside `reset_mail_api/`
6. Run Flutter with `--dart-define=RESET_MAIL_API_URL=http://localhost:8080/send-reset-code`

If `RESET_MAIL_API_URL` is not configured, the app falls back to printing the reset code to debug output for local testing.

## Project Structure

```text
lib/
├── core/
│   ├── models/
│   ├── repositories/
│   ├── services/
│   └── view_models/
├── ui/
│   ├── constants/
│   ├── routes/
│   ├── screens/
│   ├── utils/
│   └── widgets/
└── main.dart
```
"# TechApp_Mobile_Flutter" 
