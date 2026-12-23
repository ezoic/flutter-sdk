package com.ezoic.ezoic_flutter_sdk

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.view.View
import android.widget.FrameLayout
import com.ezoic.ads.sdk.adunits.EzoicBannerView
import com.ezoic.ads.sdk.adunits.EzoicBannerViewListener
import com.ezoic.ads.sdk.core.EzoicError
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

class EzoicBannerViewFactory(private val messenger: BinaryMessenger) :
  PlatformViewFactory(StandardMessageCodec.INSTANCE) {
  override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
    @Suppress("UNCHECKED_CAST")
    val params = (args as? Map<String, Any?>) ?: emptyMap()
    return EzoicBannerPlatformView(context, viewId, params, messenger)
  }
}

class EzoicBannerPlatformView(
  private val context: Context,
  viewId: Int,
  params: Map<String, Any?>,
  messenger: BinaryMessenger,
) : PlatformView {

  private val container = FrameLayout(context)
  private val channel = MethodChannel(messenger, "com.ezoic/ezoic_banner_view_$viewId")
  private val adUnitId = (params["adUnitIdentifier"] as? String)?.toIntOrNull() ?: 0
  private val sizes = (params["size"] as? String ?: "").split(",").map { it.trim() }.filter { it.isNotEmpty() }
  private val collapseOnNoFill = (params["collapseOnNoFill"] as? Boolean) ?: true
  private val lazyLoadEnabled = (params["lazyLoadEnabled"] as? Boolean) ?: true
  private val automaticSizesEnabled = (params["automaticSizesEnabled"] as? Boolean) ?: true
  private val mainHandler = Handler(Looper.getMainLooper())
  private var banner: EzoicBannerView? = null
  private var loadStarted = false
  private var disposed = false

  init {
    // The load is triggered by an explicit "load" call from Dart rather than
    // here: this view is created before Dart's onPlatformViewCreated attaches
    // its handler, so a synchronous failure (e.g. EzoicError.NotInitialized)
    // or an early event would be dropped and the widget left empty.
    channel.setMethodCallHandler { call, result ->
      when (call.method) {
        "load" -> {
          startLoad()
          result.success(null)
        }
        else -> result.notImplemented()
      }
    }
  }

  private fun startLoad() {
    // A second "load" is a no-op success; the guard survives across calls.
    if (loadStarted || disposed) return
    loadStarted = true
    val banner = EzoicBannerView(context, adUnitId)
    banner.collapseOnNoFill = collapseOnNoFill
    banner.lazyLoadEnabled = lazyLoadEnabled
    banner.automaticSizesEnabled = automaticSizesEnabled
    // The listener must be assigned before loadAd(): native loadAd() fails
    // synchronously when the SDK is uninitialized.
    banner.listener = object : EzoicBannerViewListener {
      override fun onBannerLoaded(b: EzoicBannerView) { post("onLoad", null) }
      override fun onBannerLoadFailed(b: EzoicBannerView, error: EzoicError) {
        // An extra load while one runs; the running load reports its own result.
        if (error.code == LOAD_IN_PROGRESS_CODE) return
        post("onError", mapOf("message" to error.message, "code" to error.code))
      }
      override fun onBannerImpression(b: EzoicBannerView) { post("onImpression", null) }
      override fun onBannerClicked(b: EzoicBannerView) { post("onClick", null) }
      override fun onBannerOpened(b: EzoicBannerView) { post("onOpen", null) }
      override fun onBannerClosed(b: EzoicBannerView) { post("onClose", null) }
      override fun onBannerSizeChanged(bannerView: EzoicBannerView, widthDp: Int, heightDp: Int) {
        post("onSizeChange", mapOf("width" to widthDp, "height" to heightDp))
      }
    }
    container.addView(banner)
    this.banner = banner
    // A list is an exact allowlist: only the single-size call adds automatic sizes.
    when (sizes.size) {
      0 -> banner.loadAd()
      1 -> banner.loadAd(sizes[0])
      else -> banner.loadAd(sizes)
    }
  }

  /**
   * Posts an event to Dart on the main thread, guarded by [disposed] so a late
   * SDK callback after dispose never touches the cleared channel.
   */
  private fun post(method: String, args: Any?) {
    mainHandler.post {
      if (disposed) return@post
      channel.invokeMethod(method, args)
    }
  }

  override fun getView(): View = container

  override fun dispose() {
    disposed = true
    // Clear the inbound handler: the messenger keys handlers by channel name
    // for the engine's lifetime and the closure retains this view (and its
    // Context) — view ids are never reused, so an uncleared handler leaks.
    channel.setMethodCallHandler(null)
    banner?.listener = null
    banner?.destroy()
    banner = null
    container.removeAllViews()
  }
}
