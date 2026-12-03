# QuickBite

A food delivery app for Lahore, built with Flutter. One app serves three kinds of users: **customers** who order food, **restaurants** who prepare it, and an **admin** who runs the platform. Orders move between them in real time through Firebase.

## Features

**Customer**
- Browse active restaurants and their live, in-stock menus
- Search across every restaurant's menu
- Cart limited to one restaurant at a time, with a prompt before switching
- Pick a delivery location on a map (OpenStreetMap)
- Checkout with Cash on Delivery
- Live order tracking: status timeline, rider details and a delivery map
- A pickup PIN to share with the assigned rider

**Restaurant (Kitchen Terminal)**
- Incoming orders in real time, split into Pending, Preparing and Ready tabs
- Accept or reject orders; accepting assigns a free rider automatically
- Hand orders to the rider only after checking the customer's PIN
- Manage the menu: add, edit, delete, toggle stock and upload photos

**Admin**
- Overview dashboard with restaurant, rider, customer and order stats, plus a revenue chart
- Create restaurants together with their owner's login
- Add, remove and toggle riders, or seed three sample riders for testing
- View the latest 100 orders across the platform

## Design

The UI was designed in Figma: [QuickBite Food App — Figma screens](https://www.figma.com/design/syMgkH45OZA7B29eOMPzx8/QuickBite_Food_App?node-id=0-1)

## Order flow

```
placed ──accept──> preparing ──mark ready──> ready ──PIN handover──> on_the_way ──customer confirms──> delivered
   └──reject──> rejected
```

When a restaurant accepts an order, a free rider is assigned inside a Firestore transaction, so two orders can never claim the same rider. The rider becomes free again when the order is delivered or rejected.

## Tech stack

| Area | Technology |
|---|---|
| App | Flutter / Dart, Provider for the shared cart |
| Login | Firebase Authentication (email and password) |
| Database | Cloud Firestore (real-time streams) |
| Image storage | Supabase Storage (menu and restaurant photos) |
| Maps | flutter_map with OpenStreetMap tiles, geolocator |
| Charts | fl_chart |

## Project structure

```
lib/
  main.dart            App entry: starts Firebase and Supabase
  models/              Data classes (restaurant, menu item, order, rider, ...)
  services/            Firebase and Supabase calls (auth, orders, menus, admin, storage)
  screens/             One file per screen; *_shell.dart holds each role's tab bar
  widgets/             Reusable UI pieces
  utils/               Colours, constants, validators, formatting helpers
firestore.rules        Firestore security rules
test/                  Unit and widget tests
```

## Getting started

### Requirements
- Flutter SDK (Dart 3.13 or newer)
- Android Studio or the Android SDK, for building to Android
- A Firebase project and a Supabase project

### 1. Install dependencies
```bash
git clone https://github.com/M-Usman-Shahid182/Mobile_App_Development_Project.git
cd Mobile_App_Development_Project
flutter pub get
```

### 2. Connect Firebase
The repository is already configured for the QuickBite Firebase project. To use your own project instead:
```bash
dart pub global activate flutterfire_cli
flutterfire configure
```
This regenerates `lib/firebase_options.dart` and `android/app/google-services.json`. In the Firebase console, enable **Email/Password** sign-in and create a **Firestore** database.

### 3. Deploy the security rules
```bash
firebase deploy --only firestore:rules
```

### 4. Connect Supabase (image uploads)
Put your project URL and **publishable** key in `lib/utils/supabase_config.dart`, and create a public storage bucket named `menu-images`. Never put the secret / service-role key in the app.

### 5. Run
```bash
flutter run
```

## First-time setup in the app

1. **Create an admin.** Sign up in the app, then in the Firebase console open Firestore → `users` → your user, and change `role` from `customer` to `admin`.
2. **Add riders.** Log in as the admin and tap *Add 3 sample riders* on the Riders tab, or add your own.
3. **Add a restaurant.** On the admin's Restaurants tab, create a restaurant; this also creates the owner's login.
4. **Add menu items.** Log in as the restaurant owner and add items from the Menu tab.
5. **Place an order.** Sign up as a customer, order, and follow it through the flow above.

## Building an APK

```bash
flutter build apk --debug     # quick testing build (large)
flutter build apk --release   # smaller build for sharing
```
The APK is written to `build/app/outputs/flutter-apk/`.

## Tests

```bash
flutter analyze
flutter test
```

## Author

M Usman Shahid
