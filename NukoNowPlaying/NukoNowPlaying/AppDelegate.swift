import AppKit
import SwiftUI
import ServiceManagement

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    private var panel: NSPanel?
    private let player = PlayerState()

    func applicationDidFinishLaunching(
        _ notification: Notification
    ) {
        // Dockにアプリを表示しない
        NSApp.setActivationPolicy(.accessory)

        createPanel()

        // localhost:8765 のサーバー開始
        player.start()

        // 初回起動時だけログイン時自動起動を登録
        registerLaunchAtLoginIfNeeded()
    }

    private func createPanel() {

        let width: CGFloat = 700
        let height: CGFloat = 320

        let contentView = WidgetView()
            .environmentObject(player)

        let hostingView = NSHostingView(
            rootView: contentView
        )

        let panel = NSPanel(
            contentRect: NSRect(
                x: 0,
                y: 0,
                width: width,
                height: height
            ),
            styleMask: [
                .borderless,
                .nonactivatingPanel
            ],
            backing: .buffered,
            defer: false
        )

        panel.contentView = hostingView

        // 透明なウィンドウ
        panel.isOpaque = false
        panel.backgroundColor = .clear

        // 影
        panel.hasShadow = true

        // 常に前面
        panel.level = .floating
        panel.isFloatingPanel = true

        // 他のアプリへ切り替えても消えない
        panel.hidesOnDeactivate = false

        // 全Spaceに表示
        panel.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary
        ]

        // 背景をドラッグして移動
        panel.isMovable = true
        panel.isMovableByWindowBackground = true

        // 不要なリサイズを禁止
        panel.styleMask.remove(.resizable)

        // 最初は右上
        positionTopRight(panel)

        panel.orderFrontRegardless()

        self.panel = panel
    }

    private func positionTopRight(_ panel: NSPanel) {

        guard
            let screen = NSScreen.main
        else {
            panel.center()
            return
        }

        let visibleFrame = screen.visibleFrame
        let margin: CGFloat = 24

        let x =
            visibleFrame.maxX
            - panel.frame.width
            - margin

        let y =
            visibleFrame.maxY
            - panel.frame.height
            - margin

        panel.setFrameOrigin(
            NSPoint(x: x, y: y)
        )
    }

    private func registerLaunchAtLoginIfNeeded() {

        let service = SMAppService.mainApp

        switch service.status {

        case .notRegistered:
            do {
                try service.register()
                print("Launch at login: enabled")
            } catch {
                print(
                    "Launch at login registration failed:",
                    error
                )
            }

        case .enabled:
            print("Launch at login: already enabled")

        case .requiresApproval:
            print(
                "Launch at login requires approval in System Settings."
            )

        case .notFound:
            print(
                "Launch at login service was not found."
            )

        @unknown default:
            break
        }
    }
}
