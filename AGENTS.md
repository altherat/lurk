# Lurk

A Reddit, Digg, and Lemmy client built with Flutter, inspired by Reddit is Fun. Android is the only supported target; the iOS, desktop, and web folders are untested scaffolding.

## Commands

A flavor (`combined`, `reddit`, `digg`, or `lemmy`) is always required. The app crashes at startup without one.

- Run: `flutter run --flavor combined`
- Build: `flutter build apk --release --flavor combined --split-per-abi`
- Check: `flutter analyze`. The existing issues are all in the two forked widgets listed below; don't add new ones.
- Regenerate the database code: `dart run build_runner build --delete-conflicting-outputs`

There are no useful tests. `test/widget_test.dart` is the default Flutter counter test and fails. Verify changes with `flutter analyze` and by running the app.

## Architecture

Requests go from the UI through `getApi()` (`lib/core/utils.dart`) to `ApiService` (`lib/services/api.dart`), then to an `Api` implementation (`lib/services/api/{reddit,digg,lemmy}.dart`).

- `ApiService` handles shared side effects, such as vote state and saved communities. The UI should call it, not an `Api` directly.
- `Api` implementations hold everything specific to one platform's network API and return the shared types in `lib/models/`. A new `Api` method needs an implementation for all three platforms.
- `lib/core/platforms.dart` holds per-platform configuration: URL regexes, labels, and sort options. Prefer adding a property there over checking for a specific platform in screens or widgets.
- Reddit has two clients: OAuth when the user has set a client ID, and otherwise a browser-like client that uses cookies. Reddit changes need to work with both.
- Lemmy is federated, so its host varies. Don't identify a community by platform and name alone; include the host.
- State uses `ValueNotifier`-style listenables held in static service classes (`Settings`, `UserManager`, `Communities`, `Posts`, `Comments`). Don't add a state management package.

## Gotchas

- Reddit and Digg responses are parsed inside `compute()`, which runs in another isolate. `Settings` and other static state are not initialized there, so read those values first and pass them in.
- Changing a table in `lib/core/database/tables/` requires regenerating `database.g.dart` (never edit it by hand). The app has no user base yet, so don't write migrations; clear the app's data or reinstall it after a schema change.
- A new setting touches `Constants` (default), the `Settings` table, `lib/services/settings.dart`, and `lib/screens/settings.dart`, plus the database steps above.
- `custom_refresh_indicator.dart` and `custom_search_bar.dart` are modified copies of Flutter source. Keep edits minimal and record them in the comment at the top of the file.
- Flavor definitions live in both `lib/core/flavors.dart` and `android/app/flavorizr.gradle.kts`.

## Style

- Don't run `dart format`: the code is not formatted with it, and it would rewrite nearly every file. Match the surrounding code.
- Put `else` and `catch` on their own line after the closing brace.
- Leave a blank line after a class's opening brace and before its closing brace.
- Use `package:lurk/...` imports.
- Log with `dev.log` and a `[Platform][Class]` prefix. Pass tokens and cookies through `debugTruncateLongString`.
