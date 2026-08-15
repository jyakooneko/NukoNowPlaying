import Foundation
import Combine

struct TrackInfo: Codable, Equatable {

    var title: String
    var artist: String
    var artworkURL: String
    var trackURL: String
    var isPlaying: Bool
}

@MainActor
final class PlayerState: ObservableObject {

    @Published private(set) var track = TrackInfo(
        title: "Waiting for SoundCloud",
        artist: "Play something on SoundCloud",
        artworkURL: "",
        trackURL: "",
        isPlaying: false
    )

    private var server: LocalServer?

    func start() {

        guard server == nil else {
            return
        }

        server = LocalServer { [weak self] info in

            Task { @MainActor in
                self?.track = info
            }
        }

        server?.start()
    }
}
