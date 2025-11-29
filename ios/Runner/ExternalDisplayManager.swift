import UIKit
import AVFoundation
import AVKit

class ExternalDisplayManager: NSObject {
    private var externalWindow: UIWindow?
    private var playerViewController: AVPlayerViewController?
    private var player: AVPlayer?
    private var externalScreen: UIScreen?
    private var currentVideoURL: URL?

    weak var methodChannel: FlutterMethodChannel?

    override init() {
        super.init()
        setupNotifications()
        checkForExternalScreens()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Setup

    private func setupNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenDidConnect),
            name: UIScreen.didConnectNotification,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenDidDisconnect),
            name: UIScreen.didDisconnectNotification,
            object: nil
        )
    }

    private func checkForExternalScreens() {
        if UIScreen.screens.count > 1 {
            // External screen already connected
            if let screen = UIScreen.screens.last {
                setupExternalDisplay(screen: screen)
            }
        }
    }

    // MARK: - Screen Connection Handlers

    @objc private func screenDidConnect(notification: Notification) {
        guard let newScreen = notification.object as? UIScreen else { return }
        print("[ExternalDisplay] External screen connected: \(newScreen.bounds)")

        setupExternalDisplay(screen: newScreen)
        notifyFlutter(event: "screenConnected")
    }

    @objc private func screenDidDisconnect(notification: Notification) {
        guard let disconnectedScreen = notification.object as? UIScreen else { return }
        print("[ExternalDisplay] External screen disconnected")

        if disconnectedScreen == externalScreen {
            teardownExternalDisplay()
            notifyFlutter(event: "screenDisconnected")
        }
    }

    // MARK: - External Display Setup

    private func setupExternalDisplay(screen: UIScreen) {
        externalScreen = screen

        // Create a new window for the external screen
        externalWindow = UIWindow(frame: screen.bounds)
        externalWindow?.screen = screen

        // Create a simple black view controller for the external display
        let viewController = UIViewController()
        viewController.view.backgroundColor = .black

        externalWindow?.rootViewController = viewController
        externalWindow?.isHidden = false

        print("[ExternalDisplay] External display setup complete")

        // If we have a current video, start playing it
        if let videoURL = currentVideoURL {
            playVideoOnExternalDisplay(url: videoURL)
        }
    }

    private func teardownExternalDisplay() {
        player?.pause()
        player = nil
        playerViewController?.removeFromParent()
        playerViewController = nil
        externalWindow?.isHidden = true
        externalWindow = nil
        externalScreen = nil

        print("[ExternalDisplay] External display torn down")
    }

    // MARK: - Video Playback

    func playVideoOnExternalDisplay(url: URL) {
        currentVideoURL = url

        guard let externalWindow = externalWindow,
              let rootViewController = externalWindow.rootViewController else {
            print("[ExternalDisplay] No external display available")
            return
        }

        // Create AVPlayer
        let playerItem = AVPlayerItem(url: url)
        player = AVPlayer(playerItem: playerItem)

        // Configure for external playback
        player?.allowsExternalPlayback = true
        player?.usesExternalPlaybackWhileExternalScreenIsActive = true

        // Create player view controller
        playerViewController = AVPlayerViewController()
        playerViewController?.player = player
        playerViewController?.showsPlaybackControls = true
        playerViewController?.videoGravity = .resizeAspect

        // Add to external window's view controller
        if let playerVC = playerViewController {
            rootViewController.addChild(playerVC)
            playerVC.view.frame = rootViewController.view.bounds
            playerVC.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            rootViewController.view.addSubview(playerVC.view)
            playerVC.didMove(toParent: rootViewController)
        }

        // Start playback
        player?.play()

        print("[ExternalDisplay] Video playback started on external display")
        notifyFlutter(event: "playbackStarted")
    }

    func playVideoOnExternalDisplay(urlString: String) {
        guard let url = URL(string: urlString) else {
            print("[ExternalDisplay] Invalid URL: \(urlString)")
            return
        }
        playVideoOnExternalDisplay(url: url)
    }

    func pausePlayback() {
        player?.pause()
    }

    func resumePlayback() {
        player?.play()
    }

    func stopPlayback() {
        player?.pause()
        currentVideoURL = nil
        playerViewController?.removeFromParent()
        playerViewController = nil
        player = nil
    }

    func seekTo(seconds: Double) {
        let time = CMTime(seconds: seconds, preferredTimescale: 1000)
        player?.seek(to: time)
    }

    func setPlaybackRate(_ rate: Float) {
        player?.rate = rate
    }

    // MARK: - Status Queries

    func isExternalScreenConnected() -> Bool {
        return externalScreen != nil
    }

    func getCurrentTime() -> Double {
        return player?.currentTime().seconds ?? 0
    }

    func getDuration() -> Double {
        return player?.currentItem?.duration.seconds ?? 0
    }

    // MARK: - Flutter Communication

    private func notifyFlutter(event: String, data: [String: Any]? = nil) {
        var eventData: [String: Any] = ["event": event]
        if let data = data {
            eventData.merge(data) { (_, new) in new }
        }

        DispatchQueue.main.async { [weak self] in
            self?.methodChannel?.invokeMethod("onExternalDisplayEvent", arguments: eventData)
        }
    }
}
