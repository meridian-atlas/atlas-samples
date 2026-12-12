import CoreLocation
import MeridianAtlas
import SwiftUI

/// The app's one navigation session, shown on the phone's map and on the car screen. CarPlay itself is
/// the SDK's: AtlasCarPlay, connected by the ready-made scene delegates named in Info.plist. All the app
/// does for it is below: make it, preview routes on it, show it the route, pass it each update.
@MainActor final class Drive: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = Drive()

    @Published private(set) var status = "Preview a trip, here or on the car screen"
    @Published private(set) var guiding = false

    let carPlay: AtlasCarPlay
    let map: AtlasMapView
    private let routes: AtlasRoutes
    private let multiStop: AtlasMultiStop
    private var navigation: AtlasNavigation!
    #if ATLAS_REVIEW
    /// App review builds: the reviewers drive the route without moving (Simulate drive on the phone and the car screen).
    static let developerControls = true
    #elseif DEBUG
    /// Debug builds: Simulate drive on the phone's map and the car screen only when a developer turns it on, so the app
    /// looks as it will in the App Store: `-AtlasDeveloperControls YES` at launch (the scheme's Run arguments), or
    /// `xcrun simctl spawn booted defaults write com.example.atlas.carplay AtlasDeveloperControls -bool YES`.
    static let developerControls = UserDefaults.standard.bool(forKey: "AtlasDeveloperControls")
    #endif
    #if DEBUG || ATLAS_REVIEW
    /// Review and debug builds only: a drive along the route without moving, from the phone or the car screen (with
    /// developerControls).
    private(set) var simulator: AtlasRouteSimulator?
    #endif
    private let location = CLLocationManager()
    private var ticker: Timer?
    private var guided: AtlasCarPlayTrip?
    /// How far along the trip the car is (the last update's), for "Skip this stop" from where it is.
    private var progress = 0.0

    // Princess Street to Deansgate, Manchester.
    private let origin = [-2.2409794, 53.4779903]
    private let destination = [-2.2462, 53.4823]
    private let stopNames = ["john-dalton": "John Dalton Street", "deansgate": "Deansgate"]

    private override init() {
        // Your Atlas app key: Info.plist's AtlasAPIKey, which is ATLAS_API_KEY from Config/Secrets.xcconfig (README.md).
        // The configuration defaults to the Atlas service and map viewer, so the key is all it needs.
        let apiKey = (Bundle.main.object(forInfoDictionaryKey: "AtlasAPIKey") as? String ?? "").trimmingCharacters(in: .whitespaces)
        guard !apiKey.isEmpty else {
            fatalError("No Atlas API key: copy Config/Secrets.example.xcconfig to Config/Secrets.xcconfig and set ATLAS_API_KEY (README.md).")
        }
        let atlas = try! AtlasConfiguration(apiKey: apiKey)
        routes = AtlasRoutes(configuration: atlas)
        multiStop = AtlasMultiStop(configuration: atlas)
        map = try! AtlasMapView(configuration: atlas, presentation: try! AtlasMapPresentation(navigationUI: true))
        carPlay = AtlasCarPlay(configuration: atlas)
        super.init()
        navigation = AtlasNavigation(configuration: atlas, onUpdate: { [weak self] update in self?.handle(update) })
        carPlay.onStartTrip = { [weak self] trip in self?.begin(trip) }
        carPlay.onEndGuidance = { [weak self] in self?.end() }
        // Retry on "Can't find a route" (the map's status line and the car screen): ask for a new route now.
        carPlay.onRetryReroute = { [weak self] in self?.navigation.retryReroute() }
        // "Skip this stop" in the car screen's Stops list: the app decides (here, the rest of the trip without it).
        carPlay.onSkipStop = { [weak self] stopId in self?.skip(stopId) }
        map.onRetryReroute = { [weak self] in self?.navigation.retryReroute() }
        // End on the map's trip panel: the app ends guidance, as from the car screen.
        map.onEndGuidance = { [weak self] in self?.end() }
        #if DEBUG || ATLAS_REVIEW
        let simulator = AtlasRouteSimulator(navigation: navigation, speedMultiplier: 1)
        self.simulator = simulator
        // The developer's Simulate drive: on the phone's map (beside its buttons) and the car screen, only when turned on.
        if Self.developerControls {
            map.simulator = simulator
            carPlay.simulator = simulator
        }
        #endif
        map.show(position: origin)
        carPlay.show(position: origin)
        location.delegate = self
        location.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        location.activityType = .automotiveNavigation
        location.pausesLocationUpdatesAutomatically = false
    }

    // MARK: The phone's map

    /// The app's own controls cover `controls` of the map at `mapFrame` (both on the screen): the map keeps its panels
    /// and the car clear of them. Upright they sit across the bottom of the map; on its side, down its right edge. None
    /// (`.zero`, while guiding): the map's panels go down to the home indicator.
    func keepMapClear(of controls: CGRect, on mapFrame: CGRect) {
        guard !mapFrame.isEmpty else { return }
        guard !controls.isEmpty else { return map.setInsets(.zero) }
        map.setInsets(mapFrame.width > mapFrame.height
            ? UIEdgeInsets(top: 0, left: 0, bottom: 0, right: max(0, mapFrame.maxX - controls.minX))
            : UIEdgeInsets(top: 0, left: 0, bottom: max(0, mapFrame.maxY - controls.minY), right: 0))
    }

    // MARK: Trips

    /// The routes to the destination, the quickest first, previewed on the car screen to choose from.
    func previewRoutes() async {
        do {
            async let quickest = routes.route(from: origin, to: destination)
            async let shortest = routes.route(from: origin, to: destination, profile: .shortest)
            carPlay.previewRoutes(try await [quickest, shortest], destinationName: "Deansgate", destination: destination)
            status = "Choose a route on the car screen"
        } catch { status = "No route: \(error.localizedDescription)" }
    }

    /// Two stops: John Dalton Street, then Deansgate.
    func previewStops() async {
        do {
            let trip = try await multiStop.route(AtlasMultiStopRequest(requestId: UUID().uuidString, stops: [
                AtlasRouteStop(id: "start", coordinate: origin), AtlasRouteStop(id: "john-dalton", coordinate: [-2.2449, 53.4801]),
                AtlasRouteStop(id: "deansgate", coordinate: destination),
            ]))
            carPlay.previewTrip(trip, stopNames: stopNames)
            status = "Two stops: choose Go on the car screen"
        } catch { status = "No trip: \(error.localizedDescription)" }
    }

    /// Begins guidance along the trip chosen (on the phone or the car screen).
    func begin(_ trip: AtlasCarPlayTrip) {
        do {
            switch trip {
            case .route(let route):
                _ = try navigation.begin(route.plan)
                map.show(route)
                carPlay.show(route, destinationName: "Deansgate", destination: destination)
            case .multiStop(let route):
                _ = try navigation.begin(route.plan)
                map.show(route)
                carPlay.show(route, stopNames: stopNames)
            @unknown default:   // the compiled SDK (XCFramework, library evolution) may add kinds of trip later
                status = "This kind of trip needs a newer version of the app"
                return
            }
            guided = trip
            guiding = true
            progress = 0
            status = "Guiding"
            location.requestWhenInUseAuthorization()
            location.startUpdatingLocation()
            ticker?.invalidate()
            ticker = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.navigation.tick() }
            }
        } catch { status = "Couldn't start: \(error.localizedDescription)" }
    }

    func end() {
        #if DEBUG || ATLAS_REVIEW
        simulator?.stop()
        #endif
        // The map hears the session has ended: its trip panel goes.
        if let snapshot = try? navigation.stop() { map.update(snapshot) }
        carPlay.endGuidance()
        location.stopUpdatingLocation()
        ticker?.invalidate()
        guided = nil
        guiding = false
        status = "Guidance ended"
    }

    /// The driver skipped a stop on the car screen: the rest of the trip without it, from where the car is. The last stop
    /// alone is a route to it (the session's own reroutes take it from there); more are a multi-stop trip.
    private func skip(_ stopId: String) {
        guard case .multiStop(let trip) = guided, let at = trip.legs.firstIndex(where: { $0.toStopId == stopId }) else { return }
        let rest = trip.legs[(at + 1)...].map { AtlasRouteStop(id: $0.toStopId, coordinate: trip.coordinates[$0.coordinateEndIndex]) }
        guard let last = rest.last else { return }
        let here = Self.point(trip.coordinates, at: progress)
        status = "Skipping \(stopNames[stopId] ?? "a stop")"
        Task { @MainActor in
            do {
                if rest.count == 1 {
                    begin(.route(try await routes.route(from: here, to: last.coordinate)))
                } else {
                    begin(.multiStop(try await multiStop.route(AtlasMultiStopRequest(requestId: UUID().uuidString,
                                                                                     stops: [AtlasRouteStop(id: "here", coordinate: here)] + rest))))
                }
            } catch { status = "Couldn't skip the stop: \(error.localizedDescription)" }
        }
    }

    // MARK: Navigation

    private func handle(_ update: AtlasNavigationUpdate) {
        // A new route first, so the update that brings it (and its "New route" notice) is for the route shown.
        for effect in update.effects where effect.type == "route_replaced" { if let route = effect.route { rerouted(effect, route) } }
        progress = update.snapshot.progressM
        map.update(update.snapshot)
        carPlay.update(update)
        for effect in update.effects {
            switch effect.type {
            case "stop_arrived": status = "At \(effect.stopId.flatMap { stopNames[$0] } ?? "a stop")"
            case "arrived": status = "Arrived"; guiding = false
            default: break
            }
        }
    }

    /// The session rerouted by itself (from where the car is, facing its way): show the new route on the
    /// map and the car screen. On a multi-stop trip it goes to the next stop; the rest of the trip follows.
    private func rerouted(_ effect: AtlasNavigationEffect, _ fresh: AtlasRoute) {
        if case .multiStop(let trip) = guided, let rest = try? trip.rerouted(effect, route: fresh) {
            guided = .multiStop(rest)
            map.show(rest)
            carPlay.show(rest, stopNames: stopNames)
        } else {
            guided = .route(fresh)
            map.show(fresh)
            carPlay.show(fresh, destinationName: "Deansgate", destination: destination)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        MainActor.assumeIsolated { for fix in locations { navigation.ingest(fix) } }
    }

    /// The point `metres` along `line` (longitude, latitude pairs): where the car is, for "Skip this stop".
    private static func point(_ line: [[Double]], at metres: Double) -> [Double] {
        var left = max(0, metres)
        for (a, b) in zip(line, line.dropFirst()) {
            let dx = (b[0] - a[0]) * 111_195 * cos(a[1] * .pi / 180), dy = (b[1] - a[1]) * 111_195, step = hypot(dx, dy)
            if left <= step, step > 0 { let t = left / step; return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t] }
            left -= step
        }
        return line.last ?? [0, 0]
    }
}
