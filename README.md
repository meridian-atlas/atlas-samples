# Meridian Atlas samples

Sample apps for the [Meridian Atlas](https://meridianatlas.dev) SDK: turn-by-turn guidance with lanes and speed
limits, rerouting, free drive, the 3D map, CarPlay, and routes from the Atlas service. Each sample installs the
public 1.0.1 packages and is a complete app you can run and copy from.

| Sample | Platform | What it shows |
|---|---|---|
| [`ios-carplay`](ios-carplay/) | iOS (Swift, SwiftUI) | A navigation app with CarPlay: route previews on the car screen, guidance on the phone and the car screen together, multi-stop trips, rerouting and a simulated drive |
| [`react-native`](react-native/) | iOS and Android (React Native) | Route guidance and free drive on the native core, the 3D map, a route from the Atlas service, and asking for location permission |
| [`typescript-api-quickstart`](typescript-api-quickstart/) | Node.js server | One route from the Atlas service with the server-side TypeScript client, and handling its errors |

## Get an API key

Every sample needs a key from [Atlas Studio](https://studio.meridianatlas.dev):

- the iOS and React Native apps an **app key**, made for the app's bundle ID (and on Android its package name
  and signing certificate), with **Routes**, **Navigation** and **Maps**;
- the server sample a **server key** with **Routes**.

The key is shown once. Keep it out of source control: each sample reads it from a file git ignores or from an
environment variable, and its README says where.

## ios-carplay

[`Sources/Drive.swift`](ios-carplay/Sources/Drive.swift) is everything the app does for CarPlay: make
`AtlasCarPlay`, preview routes on it, show it the route and pass it each navigation update. The phone shows the
Atlas map with its own guidance panels.

```sh
cd ios-carplay
cp Config/Secrets.example.xcconfig Config/Secrets.xcconfig   # then set ATLAS_API_KEY in it
open AtlasCarPlaySample.xcodeproj
```

Run it on an iPhone simulator, open the car screen (**I/O > External Displays > CarPlay** in Simulator) and tap
**Preview routes**. Needs Xcode 16 or later. Details: [ios-carplay/README.md](ios-carplay/README.md).
Docs: [iOS quickstart](https://meridianatlas.dev/docs/quickstart-ios) and
[CarPlay and Android Auto](https://meridianatlas.dev/docs/car-screens).

## react-native

[`App.tsx`](react-native/App.tsx) guides along a route, free drives, and with your key shows the map and an
online route.

```sh
cd react-native
npm install
cd ios && pod install && cd ..                                   # iOS only
ATLAS_API_KEY=your-app-key npx react-native start --reset-cache   # then, in another terminal:
npx react-native run-ios                                         # or run-android
```

Needs Node 22.11 or later; Xcode 16 and CocoaPods for iOS; the Android SDK and JDK 17 to 21 for Android.
Details: [react-native/README.md](react-native/README.md).
Docs: [React Native quickstart](https://meridianatlas.dev/docs/quickstart-react-native).

## typescript-api-quickstart

[`index.mjs`](typescript-api-quickstart/index.mjs) asks the Atlas service for a route and prints its distance,
time and billed units.

```sh
cd typescript-api-quickstart
npm install
cp .env.example .env    # then set ATLAS_API_KEY in it
npm start
```

Needs Node 20.6 or later. Details: [typescript-api-quickstart/README.md](typescript-api-quickstart/README.md).
Docs: [Servers (TypeScript)](https://meridianatlas.dev/docs/server-typescript).

## The packages

| Sample | Package | Version |
|---|---|---|
| `ios-carplay` | Swift package `https://github.com/meridian-atlas/atlas-swift`, library `MeridianAtlas` | 1.0.1 |
| `react-native` | `@meridian-atlas/react-native` on npm | 1.0.1 |
| `typescript-api-quickstart` | `@meridian-atlas/api` on npm | 1.0.1 |

## Documentation

- [Meridian Atlas docs](https://meridianatlas.dev/docs/): quickstarts, guides and the API reference.
- [Errors](https://meridianatlas.dev/docs/errors): every error code, what it usually means and what to fix.
- [Troubleshooting](https://meridianatlas.dev/docs/troubleshooting).

## Licence

The sample code in this repository is under the MIT licence: see [LICENSE](LICENSE). The Meridian Atlas SDK
itself (the Swift package, the npm packages and the native libraries they bring in) is under its own licence,
the [Meridian Atlas SDK Licence](https://meridianatlas.dev/legal/sdk-licence).
