package com.ezoic.ezoic_flutter_sdk

import android.content.Context
import com.ezoic.ads.sdk.adunits.EzoicBannerView
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.StandardMethodCodec
import kotlin.test.Test
import org.mockito.ArgumentCaptor
import org.mockito.ArgumentMatchers.anyString
import org.mockito.Mockito.inOrder
import org.mockito.Mockito.mock
import org.mockito.Mockito.mockConstruction
import org.mockito.Mockito.verify

class EzoicBannerPlatformViewTest {
  /** Creates the platform view, sends Dart's "load" and returns the native banner it made. */
  private fun load(params: Map<String, Any?>): EzoicBannerView {
    val messenger = mock(BinaryMessenger::class.java)
    mockConstruction(EzoicBannerView::class.java).use { banners ->
      EzoicBannerPlatformView(mock(Context::class.java), 1, params, messenger)
      val handler = ArgumentCaptor.forClass(BinaryMessenger.BinaryMessageHandler::class.java)
      verify(messenger).setMessageHandler(anyString(), handler.capture())
      val call = StandardMethodCodec.INSTANCE.encodeMethodCall(MethodCall("load", null))
      call.rewind()
      handler.value.onMessage(call) {}
      return banners.constructed().single()
    }
  }

  @Test
  fun appliesTheLoadOptionsBeforeTheLoad() {
    val banner = load(
      mapOf(
        "adUnitIdentifier" to "1",
        "size" to "300x250",
        "lazyLoadEnabled" to false,
        "automaticSizesEnabled" to false,
      )
    )
    inOrder(banner).apply {
      verify(banner).lazyLoadEnabled = false
      verify(banner).automaticSizesEnabled = false
      verify(banner).loadAd("300x250")
    }
  }

  // The native list overload never adds automatic sizes, even for one size.
  @Test
  fun aSingleSizeKeepsAutomaticSizes() {
    val banner = load(mapOf("adUnitIdentifier" to "1", "size" to "300x250"))
    verify(banner).automaticSizesEnabled = true
    verify(banner).loadAd("300x250")
  }
}
