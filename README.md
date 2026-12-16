# what_the_health

Public Health and Disease Outbreak Reporter

## Web admin panel

Run the dedicated admin app in Chrome from the project root.

```sh
flutter run -d chrome --target lib/admin_main.dart
```

Sign in with an existing Firebase administrator account. **Manage Users** lets
you search for accounts and change another user's role. **Audit Trail** shows
the recorded changes and report activity.

Create a static web build in `build/admin-web` with the following command.

```sh
flutter build web --target lib/admin_main.dart --output build/admin-web
```

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
