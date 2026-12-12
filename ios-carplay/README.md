# Atlas CarPlay sample (iOS)

A navigation app with CarPlay in a few lines: the phone shows the Atlas map with its guidance panels, and
the car screen is the SDK's `AtlasCarPlay`, connected by its ready-made scene delegates.
[`Sources/Drive.swift`](Sources/Drive.swift) is all the app does for CarPlay: make `AtlasCarPlay`, preview
routes on it, show it the route, pass it each navigation update.

It shows:

- **Route previews on the car screen:** the quickest and the shortest route to the destination, to choose from
  (`previewRoutes`), and a trip with two stops (`AtlasMultiStop`, `previewTrip`).
- **Guidance on the phone and the car screen together:** one `AtlasNavigation` session, its updates passed to
  the phone's `AtlasMapView` and to `AtlasCarPlay`.
- **Rerouting:** the session reroutes by itself; the app shows the new route on both screens, and Retry on
  "Can't find a route" asks again.
- **Stops:** "Skip this stop" in the car screen's Stops list, which the sample answers by routing the rest of
  the trip without it.
- **Ending guidance** from either screen: End on the map's trip panel (`map.onEndGuidance`) or on the car screen.
- **A simulated drive** (`AtlasRouteSimulator`) for testing in the Simulator, in debug builds only.

While guiding, the phone shows the map's own panels and nothing else, as a production app does: the trip panel
(arrival time, time and distance left) at the bottom, just above the home indicator, with End at its left.

The routes are in Manchester: Princess Street to Deansgate, and the same with a stop on John Dalton Street.
Change `origin`, `destination` and the stops in `Drive.swift` for your own.

## Requirements

- Xcode 16 or later, and the iOS Simulator (or an iPhone).
- iOS 16 or later. The SDK itself supports iOS 15.
- An Atlas **app key** (below).

## Get an API key

Sign in to [Atlas Studio](https://studio.meridianatlas.dev) and create an **app key** with your app's bundle ID
and these features: **Routes**, **Navigation** and **Maps**. The sample's bundle ID is
`com.example.atlas.carplay` unless you set your own (below). The key is shown once: keep it out of source
control.

## Run it

1. Put your key in a file git ignores:

   ```sh
   cd ios-carplay
   cp Config/Secrets.example.xcconfig Config/Secrets.xcconfig
   ```

   Then edit `Config/Secrets.xcconfig`: set `ATLAS_API_KEY` to your key, and, if your key lists another bundle
   ID, `PRODUCT_BUNDLE_IDENTIFIER` to that. `Config/Atlas.xcconfig` includes the file, and `Info.plist` passes
   the key to the app as `AtlasAPIKey`. Without a key the app stops at launch and says what to do.

2. Open `AtlasCarPlaySample.xcodeproj`. Xcode fetches the Meridian Atlas Swift package
   (`https://github.com/meridian-atlas/atlas-swift`, version 1.0.0). The project is generated from
   `project.yml` by [XcodeGen](https://github.com/yonaskolb/XcodeGen); after changing `project.yml`, run
   `xcodegen generate`.

3. Run the **AtlasCarPlaySample** scheme on an iPhone simulator, then open the car screen: in Simulator,
   **I/O > External Displays > CarPlay**.

4. Tap **Preview routes** or **Two stops** on the phone (or start from the car screen), then **Go** on the car
   screen.

To drive the route without moving, turn on the developer controls: **Product > Scheme > Edit Scheme… > Run >
Arguments** and tick `-AtlasDeveloperControls YES`. The phone's map (beside its buttons) and the car screen then
have **Simulate drive** and **Stop drive**. They are off by default, even in debug builds, so the app looks as it
will in the App Store. In code it is one line for each screen (`Drive.swift`): `map.simulator = simulator` and
`carPlay.simulator = simulator`, in `#if DEBUG || ATLAS_REVIEW`. A build for app review (`ATLAS_REVIEW`, see
`project.yml`) has them on, so reviewers can drive a route without moving.

On an iPhone, set `DEVELOPMENT_TEAM` in `Config/Secrets.xcconfig` (or choose your team in Signing &
Capabilities). The car screen also needs the CarPlay entitlement, below.

If something is wrong, the phone shows the error's message, which says what to fix. Every code is in
[Errors](https://meridianatlas.dev/docs/errors).

## What's in Info.plist

- The three CarPlay scenes (`UIApplicationSceneManifest`): the car screen
  (`CPTemplateApplicationSceneSessionRoleApplication` → `AtlasCarPlaySceneDelegate`), the dashboard
  (`CPTemplateApplicationDashboardSceneSessionRoleApplication` → `AtlasCarPlayDashboardSceneDelegate`)
  and the instrument cluster (`CPTemplateApplicationInstrumentClusterSceneSessionRoleApplication` →
  `AtlasCarPlayInstrumentClusterSceneDelegate`).
- `CPSupportsDashboardNavigationScene` and `CPSupportsInstrumentClusterNavigationScene`.
- The `location` background mode, so guidance carries on with the phone locked.
- `AtlasAPIKey`, your key, from `Config/Secrets.xcconfig`.

The entitlements file declares `com.apple.developer.carplay-maps`. Apple grants it per app, and a device
build needs a provisioning profile that has it; the Simulator's CarPlay screen works without it.

## Learn more

- [iOS quickstart](https://meridianatlas.dev/docs/quickstart-ios): the package, the key, a route, guidance and
  the map.
- [CarPlay and Android Auto](https://meridianatlas.dev/docs/car-screens): how the car screen looks and behaves,
  multi-stop trips, simulated drives and testing.
- [Errors](https://meridianatlas.dev/docs/errors) and [Troubleshooting](https://meridianatlas.dev/docs/troubleshooting).

The sample code is under the MIT licence ([LICENSE](../LICENSE)). The Meridian Atlas SDK it uses is under its
own licence: [Meridian Atlas SDK Licence](https://meridianatlas.dev/legal/sdk-licence).
