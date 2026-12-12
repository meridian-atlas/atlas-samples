# Meridian Atlas React Native sample

Route guidance and free drive on the Atlas native core, through the `@meridian-atlas/react-native` package's
native module, and with your key the 3D map and a route from the Atlas service. Everything the app does is in
[`App.tsx`](App.tsx).

It shows:

- **Navigate Deansgate:** guidance along a route the app already has (about 1 km north along Deansgate,
  Manchester), run on the device by `AtlasNavigation`.
- **Online route:** a route from the Atlas service (`AtlasRoutes`), guided by a session made with the
  configuration (so it registers its navigation leg, and reroutes by itself), on the map with its navigation
  panels.
- **Free drive:** the road's name, number and speed limit with no destination (`AtlasFreeDrive`), the app
  answering the SDK's `roads_needed` with roads of its own.
- **The map** (`AtlasMapView`): the route, the car moving along it, and free drive.
- **Location permission**, asked the platform's way before anything uses GPS: `PermissionsAndroid` on Android,
  and on iOS Core Location through the app's small `AtlasExampleLocation` module
  (`ios/MeridianAtlasExample/AtlasExampleLocation.m`). The app says what to do if location is off or only
  approximate.

## Requirements

- Node 22.11 or later.
- iOS: Xcode 16 or later and CocoaPods (`pod`). The package supports iOS 15.1 or later.
- Android: the Android SDK and JDK 17 to 21. The package supports Android 8.0 (API 26) or later.
- An Atlas **app key** for the map and the online route (below). Without one, guidance and free drive still
  run on the device.

## Get an API key

Sign in to [Atlas Studio](https://studio.meridianatlas.dev) and create an **app key** with these features:
**Routes**, **Navigation** and **Maps**. Add the sample's identifiers:

- iOS bundle ID `com.example.atlas.reactnative`;
- Android package `com.example.atlas.reactnative`, with the SHA-256 of the certificate that signs the debug
  build: `cd android && ./gradlew signingReport`. The sample's debug build is signed with React Native's
  standard debug keystore (`android/app/debug.keystore`).

The key is shown once: keep it out of source control. If you change the identifiers (the bundle ID in the
Xcode project, `applicationId` in `android/app/build.gradle`), list your own on the key.

## Run it

In this folder:

```bash
npm install                        # the app's packages, @meridian-atlas/react-native 1.0.1 among them
cd ios && pod install && cd ..     # iOS only
ATLAS_API_KEY=your-app-key npx react-native start --reset-cache   # the JavaScript bundler, then in another terminal:
npx react-native run-ios           # or run-android
```

`babel.config.js` writes `ATLAS_API_KEY` from the bundler's environment into the JavaScript bundle, so the
key is never in a committed file; start the bundler with `--reset-cache` whenever you change it. A key in an
app's bundle can be read by anyone who has the app, which is why this is an app key: Atlas accepts it only
from the bundle ID, package and certificates it lists. The service and the map viewer are Atlas's own
(`https://api.meridianatlas.dev`, `https://maps.meridianatlas.dev/v1`); `ATLAS_BASE_URL` and `ATLAS_VIEWER`
name another deployment, if Meridian gave you one.

On Android the package's native module gets the compiled Atlas core (`dev.meridianatlas:atlas-android`) from
Meridian's Maven repository, `https://maven.meridianatlas.dev`, which it adds to the app's build itself. On iOS
the core comes in the pod.

If something is wrong, the status line shows the error's message, which says what to fix. Every code is in
[Errors](https://meridianatlas.dev/docs/errors).

## Location on a simulator or emulator

The app asks for location when you first navigate or free drive. On the Android emulator, feed fixes with
`adb emu geo fix <longitude> <latitude>`. On the iOS Simulator, drive along Deansgate, Manchester, with a
position on the road about once a second:

```bash
awk 'BEGIN { n = split("53.47475 -2.25165 53.47983 -2.24868 53.48345 -2.24626", w)
  for (i = 1; i + 3 <= n; i += 2) for (s = 0; s < 40; s++)
    printf "%.7f,%.7f\n", w[i] + (w[i+2] - w[i]) * s / 40, w[i+1] + (w[i+3] - w[i+1]) * s / 40
  print w[n-1] "," w[n] }' | while read -r p; do xcrun simctl location booted set "$p"; sleep 1; done
```

Not `xcrun simctl location booted start`: between waypoints it curves off a diagonal road (35 m off this one),
and guidance rightly sees the car leave the route.

## Learn more

- [React Native quickstart](https://meridianatlas.dev/docs/quickstart-react-native): installing the package,
  the key, a route, guidance and the map.
- [React Native package](https://meridianatlas.dev/docs/package-react-native) and
  [Free drive](https://meridianatlas.dev/docs/free-drive).
- [Errors](https://meridianatlas.dev/docs/errors) and [Troubleshooting](https://meridianatlas.dev/docs/troubleshooting).

The sample code is under the MIT licence ([LICENSE](../LICENSE)). The Meridian Atlas SDK it uses is under its
own licence: [Meridian Atlas SDK Licence](https://meridianatlas.dev/legal/sdk-licence).
