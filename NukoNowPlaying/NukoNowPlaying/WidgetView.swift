import SwiftUI
import AppKit
import Combine

struct WidgetView: View {

    @EnvironmentObject
    private var player: PlayerState

    private let windowWidth: CGFloat = 480
    private let windowHeight: CGFloat = 180

    var body: some View {

        ZStack {

            // MARK: - Blurred artwork background

            ArtworkImage(
                url: artworkURL
            ) { image in

                image
                    .resizable()
                    .scaledToFill()
                    .blur(radius: 28)
                    .scaleEffect(1.15)
                    .opacity(0.52)

            } placeholder: {

                Color.black
                    .opacity(0.18)
            }


            Rectangle()
                .fill(.ultraThinMaterial)
                .opacity(0.74)


            Rectangle()
                .fill(
                    Color.black.opacity(0.10)
                )


            // MARK: - Content

            HStack(spacing: 16) {

                artwork

                information
            }
            .padding(16)
        }

        .frame(
            minWidth: 360,
            idealWidth: windowWidth,
            maxWidth: .infinity,
            minHeight: 135,
            idealHeight: windowHeight,
            maxHeight: .infinity
        )

        .clipShape(
            RoundedRectangle(
                cornerRadius: 22,
                style: .continuous
            )
        )

        .overlay {

            RoundedRectangle(
                cornerRadius: 22,
                style: .continuous
            )
            .stroke(
                Color.white.opacity(0.13),
                lineWidth: 1
            )
        }

        .shadow(
            color: .black.opacity(0.30),
            radius: 20,
            x: 0,
            y: 10
        )

        .background(
            WindowConfigurator()
                .frame(
                    width: 0,
                    height: 0
                )
        )

        .contextMenu {

            if !player.track.trackURL.isEmpty {

                Button {

                    openCurrentTrack()

                } label: {

                    Label(
                        "SoundCloudで開く",
                        systemImage: "arrow.up.right"
                    )
                }
            }


            Divider()


            Button {

                NSApp.terminate(nil)

            } label: {

                Label(
                    "終了",
                    systemImage: "power"
                )
            }
        }
    }


    // MARK: - Artwork

    private var artwork: some View {

        ArtworkImage(
            url: artworkURL
        ) { image in

            image
                .resizable()
                .scaledToFill()

        } placeholder: {

            placeholderArtwork
        }

        .frame(
            width: 148,
            height: 148
        )

        .clipShape(
            RoundedRectangle(
                cornerRadius: 16,
                style: .continuous
            )
        )

        .overlay {

            if player.track.isPlaying {

                RoundedRectangle(
                    cornerRadius: 16,
                    style: .continuous
                )
                .stroke(
                    Color.white.opacity(0.18),
                    lineWidth: 1
                )
            }
        }
    }


    // MARK: - Information

    private var information: some View {

        VStack(
            alignment: .leading,
            spacing: 0
        ) {

            HStack {

                Text("NOW PLAYING")
                    .font(
                        .system(
                            size: 10,
                            weight: .medium
                        )
                    )
                    .tracking(0.6)


                Spacer()


                Image(
                    systemName:
                        player.track.isPlaying
                        ? "waveform"
                        : "pause.fill"
                )
                .font(
                    .system(
                        size: 15,
                        weight: .semibold
                    )
                )
                .foregroundStyle(
                    Color.white.opacity(0.78)
                )
            }


            Spacer()


            Text(
                player.track.title
            )
            .font(
                .system(
                    size: 20,
                    weight: .bold
                )
            )
            .foregroundStyle(.white)
            .lineLimit(2)
            .minimumScaleFactor(0.70)


            Text(
                player.track.artist
            )
            .font(
                .system(
                    size: 14,
                    weight: .regular
                )
            )
            .foregroundStyle(
                Color.white.opacity(0.72)
            )
            .lineLimit(1)
            .truncationMode(.tail)
            .padding(.top, 2)


            Spacer()


            HStack(spacing: 5) {

                Image(
                    systemName:
                        "cloud.fill"
                )
                .font(
                    .system(
                        size: 10,
                        weight: .semibold
                    )
                )


                Text(
                    player.track.isPlaying
                    ? "SOUNDCLOUD"
                    : "PAUSED"
                )
                .font(
                    .system(
                        size: 9,
                        weight: .semibold
                    )
                )
                .tracking(0.8)
            }
            .foregroundStyle(
                Color.white.opacity(0.55)
            )
        }

        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .leading
        )
    }


    // MARK: - Helpers

    private var artworkURL: URL? {

        guard
            !player.track.artworkURL.isEmpty
        else {

            return nil
        }

        return URL(
            string:
                player.track.artworkURL
        )
    }


    private var placeholderArtwork: some View {

        RoundedRectangle(
            cornerRadius: 16,
            style: .continuous
        )

        .fill(
            Color.white.opacity(0.10)
        )

        .overlay {

            Image(
                systemName:
                    "music.note"
            )
            .font(
                .system(
                    size: 38,
                    weight: .medium
                )
            )
            .foregroundStyle(
                Color.white.opacity(0.35)
            )
        }
    }


    private func openCurrentTrack() {

        guard
            let url =
                URL(
                    string:
                        player.track.trackURL
                )
        else {

            return
        }

        NSWorkspace.shared.open(url)
    }
}


// ==================================================
// MARK: - Artwork Image
// ==================================================

private struct ArtworkImage<
    Content: View,
    Placeholder: View
>: View {

    let url: URL?

    let content:
        (Image) -> Content

    let placeholder:
        () -> Placeholder


    @StateObject
    private var loader =
        ArtworkImageLoader()


    init(
        url: URL?,
        @ViewBuilder content:
            @escaping (Image) -> Content,
        @ViewBuilder placeholder:
            @escaping () -> Placeholder
    ) {

        self.url = url
        self.content = content
        self.placeholder = placeholder
    }


    var body: some View {

        Group {

            if let image =
                loader.image {

                content(image)

            } else {

                placeholder()
                    .overlay {

                        if loader.isLoading {

                            ProgressView()
                                .controlSize(.small)
                        }
                    }
            }
        }

        .onAppear {

            loader.load(
                url: url
            )
        }

        .onChange(of: url) {
            loader.load(
                url: url
            )
        }
    }
}


// ==================================================
// MARK: - Artwork Loader
// ==================================================

private final class ArtworkImageLoader:
    ObservableObject {

    @Published
    var image: Image?

    @Published
    var isLoading = false


    private var currentURL: URL?

    private var task:
        URLSessionDataTask?


    deinit {

        task?.cancel()
    }


    func load(url: URL?) {

        // URLがない場合

        guard let url else {

            task?.cancel()

            task = nil
            currentURL = nil
            image = nil
            isLoading = false

            return
        }


        // 同じ画像を再取得しない

        if currentURL == url {

            if image != nil ||
                isLoading {

                return
            }
        }


        task?.cancel()


        currentURL = url
        image = nil
        isLoading = true


        print(
            "[NukoNowPlaying Artwork] loading:",
            url.absoluteString
        )


        var request =
            URLRequest(
                url: url,
                cachePolicy:
                    .returnCacheDataElseLoad,
                timeoutInterval: 15
            )


        // SoundCloud CDNに対して
        // 普通のブラウザに近いリクエストを送る

        request.setValue(
            "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15",
            forHTTPHeaderField:
                "User-Agent"
        )

        request.setValue(
            "https://soundcloud.com/",
            forHTTPHeaderField:
                "Referer"
        )

        request.setValue(
            "image/avif,image/webp,image/apng,image/svg+xml,image/*,*/*;q=0.8",
            forHTTPHeaderField:
                "Accept"
        )


        let requestedURL = url


        task =
            URLSession.shared.dataTask(
                with: request
            ) { [weak self] data, response, error in


                // エラー

                if let error {

                    print(
                        "[NukoNowPlaying Artwork] ERROR:",
                        error.localizedDescription
                    )


                    if let urlError =
                        error as? URLError {

                        print(
                            "[NukoNowPlaying Artwork] URLError:",
                            urlError.code.rawValue,
                            urlError.code
                        )
                    }


                    DispatchQueue.main.async {

                        guard
                            self?.currentURL ==
                            requestedURL
                        else {

                            return
                        }


                        self?.isLoading =
                            false
                    }


                    return
                }


                // HTTPレスポンス

                if let http =
                    response as?
                    HTTPURLResponse {

                    print(
                        "[NukoNowPlaying Artwork] HTTP:",
                        http.statusCode,
                        http.mimeType ?? "unknown"
                    )


                    guard
                        http.statusCode >= 200 &&
                        http.statusCode < 300
                    else {

                        DispatchQueue.main.async {

                            guard
                                self?.currentURL ==
                                requestedURL
                            else {

                                return
                            }


                            self?.isLoading =
                                false
                        }


                        return
                    }
                }


                // データ確認

                guard
                    let data,
                    !data.isEmpty
                else {

                    print(
                        "[NukoNowPlaying Artwork] ERROR: empty response"
                    )


                    DispatchQueue.main.async {

                        guard
                            self?.currentURL ==
                            requestedURL
                        else {

                            return
                        }


                        self?.isLoading =
                            false
                    }


                    return
                }


                print(
                    "[NukoNowPlaying Artwork] received:",
                    data.count,
                    "bytes"
                )


                // NSImageとしてデコード

                guard
                    let nsImage =
                        NSImage(
                            data: data
                        )
                else {

                    print(
                        "[NukoNowPlaying Artwork] ERROR: NSImage decode failed"
                    )


                    DispatchQueue.main.async {

                        guard
                            self?.currentURL ==
                            requestedURL
                        else {

                            return
                        }


                        self?.isLoading =
                            false
                    }


                    return
                }


                let swiftUIImage =
                    Image(
                        nsImage:
                            nsImage
                    )


                // SwiftUIへ反映

                DispatchQueue.main.async {

                    guard
                        self?.currentURL ==
                        requestedURL
                    else {

                        return
                    }


                    self?.image =
                        swiftUIImage

                    self?.isLoading =
                        false


                    print(
                        "[NukoNowPlaying Artwork] SUCCESS"
                    )
                }
            }


        task?.resume()
    }
}


// ==================================================
// MARK: - Window configuration
// ==================================================

private struct WindowConfigurator:
    NSViewRepresentable {


    func makeNSView(
        context: Context
    ) -> NSView {

        ConfiguratorView()
    }


    func updateNSView(
        _ nsView: NSView,
        context: Context
    ) {
    }


    private final class ConfiguratorView:
        NSView {


        override func viewDidMoveToWindow() {

            super.viewDidMoveToWindow()


            guard
                let window = window
            else {

                return
            }


            configure(
                window
            )
        }


        private func configure(
            _ window: NSWindow
        ) {

            // ------------------------------------------
            // 普通のウィンドウ
            // ------------------------------------------

            window.level =
                .normal


            // ------------------------------------------
            // タイトルバーを透明化
            // ------------------------------------------

            window.titleVisibility =
                .hidden

            window.titlebarAppearsTransparent =
                true


            // ------------------------------------------
            // リサイズ可能
            // ------------------------------------------

            window.styleMask.insert(
                .resizable
            )


            // ------------------------------------------
            // 背景透明
            // ------------------------------------------

            window.isOpaque =
                false

            window.backgroundColor =
                .clear


            // ------------------------------------------
            // 背景ドラッグで移動
            // ------------------------------------------

            window.isMovableByWindowBackground =
                true


            // ------------------------------------------
            // 8 : 3 固定
            // ------------------------------------------

            window.contentAspectRatio =
                NSSize(
                    width: 8,
                    height: 3
                )


            // ------------------------------------------
            // 最小サイズ
            // ------------------------------------------

            window.minSize =
                NSSize(
                    width: 360,
                    height: 135
                )


            // ------------------------------------------
            // 初期サイズ
            // ------------------------------------------

            if window.frame.width < 360 ||
                window.frame.height < 135 {

                window.setContentSize(
                    NSSize(
                        width: 480,
                        height: 180
                    )
                )
            }


            // ------------------------------------------
            // 影はSwiftUI側で描画
            // ------------------------------------------

            window.hasShadow =
                false
        }
    }
}
