import Flutter
import UIKit
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var externalDisplayManager: ExternalDisplayManager?
  private var externalDisplayChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    // Configure audio session for media playback
    // Important: Using .playback category allows background audio/video playback
    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playback, mode: .moviePlayback, options: [.allowAirPlay, .allowBluetoothA2DP])
      try session.setActive(true)
    } catch {
      print("Failed to configure audio session: \(error)")
    }

    application.beginReceivingRemoteControlEvents()

    // Setup external display support
    setupExternalDisplayChannel()

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func setupExternalDisplayChannel() {
    guard let controller = window?.rootViewController as? FlutterViewController else {
      print("Failed to get FlutterViewController")
      return
    }

    externalDisplayChannel = FlutterMethodChannel(
      name: "com.plezy.external_display",
      binaryMessenger: controller.binaryMessenger
    )

    externalDisplayManager = ExternalDisplayManager()
    externalDisplayManager?.methodChannel = externalDisplayChannel

    externalDisplayChannel?.setMethodCallHandler { [weak self] (call, result) in
      guard let self = self else { return }

      switch call.method {
      case "isExternalScreenConnected":
        let isConnected = self.externalDisplayManager?.isExternalScreenConnected() ?? false
        result(isConnected)

      case "playVideo":
        if let args = call.arguments as? [String: Any],
           let url = args["url"] as? String {
          self.externalDisplayManager?.playVideoOnExternalDisplay(urlString: url)
          result(true)
        } else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing url parameter", details: nil))
        }

      case "pausePlayback":
        self.externalDisplayManager?.pausePlayback()
        result(true)

      case "resumePlayback":
        self.externalDisplayManager?.resumePlayback()
        result(true)

      case "stopPlayback":
        self.externalDisplayManager?.stopPlayback()
        result(true)

      case "seekTo":
        if let args = call.arguments as? [String: Any],
           let seconds = args["seconds"] as? Double {
          self.externalDisplayManager?.seekTo(seconds: seconds)
          result(true)
        } else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing seconds parameter", details: nil))
        }

      case "setPlaybackRate":
        if let args = call.arguments as? [String: Any],
           let rate = args["rate"] as? Double {
          self.externalDisplayManager?.setPlaybackRate(Float(rate))
          result(true)
        } else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing rate parameter", details: nil))
        }

      case "getCurrentTime":
        let time = self.externalDisplayManager?.getCurrentTime() ?? 0
        result(time)

      case "getDuration":
        let duration = self.externalDisplayManager?.getDuration() ?? 0
        result(duration)

      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
