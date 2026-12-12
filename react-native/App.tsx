// Meridian Atlas example: route guidance and free drive on the native core, and with your key
// the 3D map and a route from the Atlas service.
// GPS comes from the device (on a simulator or emulator, a simulated drive).
import React, { useEffect, useMemo, useState } from "react";
import { Button, NativeEventEmitter, NativeModules, PermissionsAndroid, Platform, StyleSheet, Text, View, requireNativeComponent } from "react-native";
import { SafeAreaProvider, SafeAreaView } from "react-native-safe-area-context";
import {
  ATLAS_MAP_VIEW,
  AtlasFreeDrive,
  AtlasNavigation,
  AtlasRoutes,
  atlasAppIdentity,
  atlasConfiguration,
  atlasMapPresentation,
  atlasMapRoute,
  createAtlasNativeBridges,
  type AtlasFreeDriveSnapshot,
  type AtlasMapViewProps,
  type AtlasNavigationSnapshot,
  type AtlasRoad,
  type AtlasRoute,
  type AtlasRoutePlan,
} from "@meridian-atlas/react-native";

const AtlasMapView = requireNativeComponent<AtlasMapViewProps>(ATLAS_MAP_VIEW);

/**
 * Your Atlas app key, from the environment the bundler runs in (babel.config.js writes it into
 * the bundle, so it's never in a committed file):
 *   ATLAS_API_KEY=your-app-key npx react-native start --reset-cache
 * With a key, the example shows the map and the online route. Without one it contacts no server:
 * guidance and free drive run on the device, with no map. The service and the map viewer are
 * Atlas's own unless ATLAS_BASE_URL and ATLAS_VIEWER name another deployment.
 */
declare const process: { env: { ATLAS_BASE_URL?: string; ATLAS_API_KEY?: string; ATLAS_VIEWER?: string } }; // replaced when bundled
const atlasBaseUrl = process.env.ATLAS_BASE_URL;
const atlasApiKey = process.env.ATLAS_API_KEY;

/** The online route: from the south end of Deansgate, Manchester, to Regent Road, Salford. */
const onlineOrigin = [-2.2511, 53.4747] as const;
const onlineDestination = [-2.27, 53.477] as const;

/** North along Deansgate, Manchester (about 1 km). */
const route: AtlasRoutePlan = {
  id: "deansgate",
  mapVersion: "example",
  coordinates: [[-2.25165, 53.47475], [-2.24868, 53.47983], [-2.24626, 53.48345]],
};

/** The same street for free drive, answered when the SDK asks for roads. */
const roads: AtlasRoad[] = [
  { id: "deansgate", name: "Deansgate", ref: "A56", highway: "primary", maxspeed: "20 mph", coordinates: route.coordinates },
];

/** What to tell the driver when location is off or too rough to guide by. */
const locationDenied = "Location is off for this app, so it can't guide you. Allow location for MeridianAtlasExample in Settings, then try again.";
const locationApproximate = "Turn on Precise Location for MeridianAtlasExample in Settings: approximate location is too rough to guide by.";

/**
 * Asks for location the platform's way (the prompt, the first time): null when the app may
 * navigate, else what to tell the driver. The Atlas module never asks for permission itself.
 * Android: PermissionsAndroid, fine and coarse together (Android 12 and later ignore a request
 * for fine alone), and notifications on Android 13 and later so the navigation notification
 * shows. iOS: Core Location, through the app's AtlasExampleLocation module.
 */
async function askForLocation(): Promise<string | null> {
  if (Platform.OS === "android") {
    const { ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION, POST_NOTIFICATIONS } = PermissionsAndroid.PERMISSIONS;
    const results = await PermissionsAndroid.requestMultiple([
      ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION, ...(Number(Platform.Version) >= 33 ? [POST_NOTIFICATIONS] : []),
    ]);
    const granted = PermissionsAndroid.RESULTS.GRANTED;
    if (results[ACCESS_FINE_LOCATION] === granted) return null;
    return results[ACCESS_COARSE_LOCATION] === granted ? locationApproximate : locationDenied;
  }
  const status: string = await NativeModules.AtlasExampleLocation.request();
  return status === "granted" ? null : status === "approximate" ? locationApproximate : locationDenied;
}

export default function App() {
  const { navigation, freeDrive, atlas, routes } = useMemo(() => {
    const bridges = createAtlasNativeBridges(NativeModules.MeridianAtlas, NativeEventEmitter);
    // atlasAppIdentity names this app on every request, so an app key made for it works.
    const atlas = atlasApiKey
      ? atlasConfiguration({ apiKey: atlasApiKey, baseUrl: atlasBaseUrl, viewerUrl: process.env.ATLAS_VIEWER, appIdentity: atlasAppIdentity(NativeModules.MeridianAtlas) })
      : undefined;
    return {
      atlas,
      routes: atlas && new AtlasRoutes(atlas),
      // With the configuration, the session registers each destination's navigation leg itself.
      navigation: new AtlasNavigation(bridges.navigation, atlas),
      freeDrive: new AtlasFreeDrive(bridges.freeDrive),
    };
  }, []);
  const [status, setStatus] = useState("Starting");
  const [detail, setDetail] = useState("");
  const [updates, setUpdates] = useState(0);
  const [mapRoute, setMapRoute] = useState<AtlasRoutePlan | null>(null);
  const [onlineRoute, setOnlineRoute] = useState<AtlasRoute | null>(null); // the online route the map shows, with its guidance
  // The map's route: the online route with its guidance, or the plan as it is (its guidance and speed limits too).
  const shownRoute = useMemo(() => (onlineRoute ? atlasMapRoute(onlineRoute) : mapRoute), [onlineRoute, mapRoute]);
  const [snapshot, setSnapshot] = useState<AtlasNavigationSnapshot | null>(null);
  const [freeSnapshot, setFreeSnapshot] = useState<AtlasFreeDriveSnapshot | null>(null);
  const [mapPosition, setMapPosition] = useState<readonly [number, number] | null>(null); // free drive: where the map opened

  useEffect(() => {
    const stops: (() => void)[] = [];
    (async () => {
      await navigation.initialize();
      await freeDrive.initialize();
      setStatus("Ready");
      stops.push(navigation.subscribe((update) => {
        for (const effect of update.effects)
          if (effect.type === "request_reroute" && effect.requestId && routes) {
            // The effect carries the leg, so the reroute is included in it; with no route the session asks again.
            const { requestId } = effect;
            void routes.reroute(effect).then((route) => route, () => undefined).then(async (route) => {
              await navigation.completeReroute(requestId, route?.plan);
              if (route) setOnlineRoute(route); // swapped in place on the map
            });
          }
        const s = update.snapshot;
        setSnapshot(s);
        setUpdates((n) => n + 1);
        setStatus(`Navigation: ${s.phase}`);
        setDetail(`${Math.round(s.progressM)} m along · ${s.remainingM == null ? "?" : Math.round(s.remainingM)} m to go` +
          (s.measuredSpeedMps == null ? "" : ` · ${Math.round(s.measuredSpeedMps * 2.237)} mph`) +
          (navigation.legId ? " · leg registered" : ""));
      }, (error) => setStatus(`Navigation: ${error.message}`))); // e.g. leg_registration_failed
      stops.push(freeDrive.subscribe((update) => {
        for (const effect of update.effects)
          if (effect.type === "roads_needed") void freeDrive.setRoads(effect.centre, effect.radiusM, roads);
        const s = update.snapshot;
        setFreeSnapshot(s);
        setMapPosition((opened) => opened ?? s.matchedCoordinate);
        setUpdates((n) => n + 1);
        setStatus(`Free drive: ${s.phase}`);
        setDetail([s.roadName, s.roadRef, s.speedLimit && `${s.speedLimit.value} ${s.speedLimit.unit}`].filter(Boolean).join(" · "));
      }));
    })().catch((error) => setStatus(`Error: ${error.message}`));
    return () => stops.forEach((stop) => stop());
  }, [navigation, freeDrive, routes]);

  const needLocation = (why: string) => { setStatus("Location needed"); setDetail(why); };
  const run = (action: () => Promise<unknown>) => () => void action().catch((error) => {
    // The module's own check (Android): permission was withdrawn since the app asked.
    if (error?.code === "location_permission_required") needLocation(locationDenied);
    else setStatus(`Error: ${error.message}`);
  });
  /** Asks for location before anything that uses GPS; false (and says why) when it can't be used. */
  const locationAllowed = async () => {
    const why = await askForLocation();
    if (why) needLocation(why);
    return !why;
  };

  return (
    <SafeAreaProvider>
    <SafeAreaView style={styles.screen}>
      <Text style={styles.title}>Meridian Atlas</Text>
      <Text style={styles.status}>{status}</Text>
      <Text>{detail}</Text>
      <Text>{updates} updates</Text>
      {!atlas && <Text style={styles.hint}>No ATLAS_API_KEY: guidance runs on the device, with no map or online route (see README.md).</Text>}
      <View style={styles.buttons}>
        <Button title="Navigate Deansgate" onPress={run(async () => {
          await freeDrive.stop();
          if (!await locationAllowed()) return;
          await navigation.begin(route); setMapPosition(null); setOnlineRoute(null); setMapRoute(route);
        })} />
        {routes && <Button title="Online route" onPress={run(async () => {
          // A route from the Atlas service, guided with its leg registered and the map keyed.
          const online = await routes.route({ origin: onlineOrigin, destination: onlineDestination });
          await freeDrive.stop();
          if (!await locationAllowed()) return;
          await navigation.begin(online.plan); // registers the leg to the route's end
          setMapPosition(null); setOnlineRoute(online); setMapRoute(online.plan);
        })} />}
        <Button title="Free drive" onPress={run(async () => {
          await navigation.stop(); setMapRoute(null); setOnlineRoute(null); setMapPosition(null);
          if (await locationAllowed()) await freeDrive.begin();
        })} />
        <Button title="Stop" onPress={run(async () => { await navigation.stop(); await freeDrive.stop(); setStatus("Stopped"); setMapRoute(null); setOnlineRoute(null); setMapPosition(null); })} />
      </View>
      {atlas && (mapRoute || mapPosition) && (
        <AtlasMapView key={mapRoute?.id ?? "free drive"} style={styles.map}
          configuration={atlas} // the viewer gets the key for its scenery, and its address
          presentation={onlineRoute ? atlasMapPresentation({ navigationUI: true }) : undefined}
          route={shownRoute} snapshot={snapshot} position={mapPosition} freeDriveSnapshot={freeSnapshot}
          onMapError={(event) => setStatus(`Map: ${event.nativeEvent.message}`)}
          onMapWarning={(event) => { if (event.nativeEvent.active) setStatus(`Map: ${event.nativeEvent.message}`); }} />
      )}
    </SafeAreaView>
    </SafeAreaProvider>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, padding: 24, gap: 8, backgroundColor: "#fff" },
  title: { fontSize: 22, fontWeight: "600", marginTop: 24 },
  status: { fontSize: 26, marginTop: 24 },
  hint: { color: "#666" },
  buttons: { marginTop: 24, gap: 12 },
  map: { flex: 1, marginTop: 12 },
});
