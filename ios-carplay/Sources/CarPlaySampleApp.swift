import MeridianAtlas
import SwiftUI

@main
struct CarPlaySampleApp: App {
    @StateObject private var drive = Drive.shared

    var body: some Scene {
        WindowGroup {
            PhoneView(drive: drive)
        }
    }
}

/// The phone: the Atlas map with its own guidance panels, and the trip's controls. The car screen is the
/// SDK's (AtlasCarPlay). While guiding, the map's panels are all there is, as in a production app: the trip panel
/// at the bottom with its End, and (developerControls only) Simulate drive beside the map buttons.
struct PhoneView: View {
    @ObservedObject var drive: Drive
    private let navy = Color(red: 0x1B / 255, green: 0x3A / 255, blue: 0x6B / 255)

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            MapView(map: drive.map)
                .background(GeometryReader { box in Color.clear.preference(key: ScreenFrames.self, value: ["map": box.frame(in: .global)]) })
                .ignoresSafeArea()
            // Bottom right, to start a trip (the car screen can too). The map is told what they cover
            // (Drive.keepMapClear), so its own panels and the car keep clear of them, as they do of the Dynamic Island
            // and the home indicator; once guiding they go, and the map's trip panel sits at the bottom.
            if !drive.guiding {
                VStack(alignment: .trailing, spacing: 10) {
                    Text(drive.status).font(.subheadline.weight(.semibold)).foregroundStyle(.white).multilineTextAlignment(.trailing)
                        .lineLimit(3)
                    VStack(alignment: .trailing, spacing: 8) {
                        button("Preview routes") { Task { await drive.previewRoutes() } }
                        button("Two stops") { Task { await drive.previewStops() } }
                    }
                }
                .padding(14)
                .frame(maxWidth: 220, alignment: .trailing)
                .background(navy.opacity(0.94), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .background(GeometryReader { box in Color.clear.preference(key: ScreenFrames.self, value: ["controls": box.frame(in: .global)]) })
                .padding(16)
            }
        }
        .onPreferenceChange(ScreenFrames.self) { frames in
            // No controls (guiding): nothing of the map is covered.
            if let map = frames["map"] { drive.keepMapClear(of: frames["controls"] ?? .zero, on: map) }
        }
    }

    private func button(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(Color.white.opacity(0.14), in: Capsule())
            .foregroundStyle(.white)
    }
}

/// Where the map and the trip's controls are on the screen, together, so a change to either is seen with the other.
private struct ScreenFrames: PreferenceKey {
    static var defaultValue: [String: CGRect] = [:]
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) { value.merge(nextValue()) { _, new in new } }
}

struct MapView: UIViewRepresentable {
    let map: AtlasMapView
    func makeUIView(context: Context) -> AtlasMapView { map }
    func updateUIView(_ view: AtlasMapView, context: Context) {}
}
