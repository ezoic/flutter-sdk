import Flutter
import UIKit
#if canImport(EzoicAdsSDKBinary)
import EzoicAdsSDKBinary
#else
import EzoicAdsSDK
#endif

class EzoicBannerViewFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger
  init(messenger: FlutterBinaryMessenger) { self.messenger = messenger }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    return EzoicBannerPlatformView(frame: frame, viewId: viewId, args: args, messenger: messenger)
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol { FlutterStandardMessageCodec.sharedInstance() }
}

class EzoicBannerPlatformView: NSObject, FlutterPlatformView, EzoicBannerViewDelegate {
  private let container = UIView()
  private let channel: FlutterMethodChannel
  private let adUnitId: Int
  private let sizes: [String]
  private let collapseOnNoFill: Bool
  private let lazyLoadEnabled: Bool
  private let automaticSizesEnabled: Bool
  private var banner: EzoicBannerView?
  private var loadStarted = false

  init(frame: CGRect, viewId: Int64, args: Any?, messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "com.ezoic/ezoic_banner_view_\(viewId)", binaryMessenger: messenger)
    let params = args as? [String: Any]
    adUnitId = Int(params?["adUnitIdentifier"] as? String ?? "") ?? 0
    sizes = (params?["size"] as? String ?? "").split(separator: ",").map { String($0) }
    collapseOnNoFill = (params?["collapseOnNoFill"] as? Bool) ?? true
    lazyLoadEnabled = (params?["lazyLoadEnabled"] as? Bool) ?? true
    automaticSizesEnabled = (params?["automaticSizesEnabled"] as? Bool) ?? true
    super.init()
    // The widget shrinks to zero while collapsed but keeps this view mounted;
    // clip so the banner never draws outside the widget's box.
    container.clipsToBounds = true
    // The load is triggered by an explicit "load" call from Dart rather than
    // here: this view is created before Dart's onPlatformViewCreated attaches
    // its handler, so a synchronous failure (e.g. not initialized) or an early
    // event would be dropped and the widget left empty.
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(nil)
        return
      }
      switch call.method {
      case "load":
        self.startLoad()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func startLoad() {
    // A second "load" is a no-op success; the guard survives across calls.
    if loadStarted { return }
    loadStarted = true
    let view = EzoicBannerView(adUnitIdentifier: adUnitId)
    view.collapseOnNoFill = collapseOnNoFill
    view.lazyLoadEnabled = lazyLoadEnabled
    view.automaticSizesEnabled = automaticSizesEnabled
    // Assign the delegate BEFORE loadAd(): native loadAd() fails synchronously
    // when the SDK is uninitialized, so onError must already be wired.
    view.delegate = self
    view.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(view)
    NSLayoutConstraint.activate([
      view.centerXAnchor.constraint(equalTo: container.centerXAnchor),
      view.centerYAnchor.constraint(equalTo: container.centerYAnchor),
    ])
    banner = view
    // A list is an exact allowlist: only the single-size call adds automatic sizes.
    switch sizes.count {
    case 0: view.loadAd()
    case 1: view.loadAd(size: sizes[0])
    default: view.loadAd(sizes: sizes)
    }
  }

  func view() -> UIView { container }

  func bannerViewDidLoad(_ bannerView: EzoicBannerView) { channel.invokeMethod("onLoad", arguments: nil) }
  func bannerView(_ bannerView: EzoicBannerView, didFailToLoadWithError error: EzoicError) {
    // An extra load while one runs; the running load reports its own result.
    if error.code == ezoicLoadInProgressCode { return }
    channel.invokeMethod("onError", arguments: ["message": error.localizedDescription, "code": error.code])
  }
  func bannerViewDidRecordImpression(_ bannerView: EzoicBannerView) { channel.invokeMethod("onImpression", arguments: nil) }
  func bannerViewDidRecordClick(_ bannerView: EzoicBannerView) { channel.invokeMethod("onClick", arguments: nil) }
  func bannerViewWillPresentScreen(_ bannerView: EzoicBannerView) { channel.invokeMethod("onOpen", arguments: nil) }
  func bannerViewDidDismissScreen(_ bannerView: EzoicBannerView) { channel.invokeMethod("onClose", arguments: nil) }
  func bannerView(_ bannerView: EzoicBannerView, didChangeSize size: CGSize) {
    channel.invokeMethod("onSizeChange", arguments: ["width": size.width, "height": size.height])
  }

  // Flutter releases the platform view on dispose; iOS has no dispose callback.
  deinit {
    // Release the handler block the messenger holds per channel name; the
    // [weak self] capture keeps the view collectable either way.
    channel.setMethodCallHandler(nil)
    banner?.destroy()
  }
}
