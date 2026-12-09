package com.ezoic.ezoic_flutter_sdk

/**
 * Native `EzoicError.LoadInProgress` (1.28.0): `loadAd()` was called while the
 * view's previous load was still running. The running load continues and
 * reports its own result, so the ad views treat it as no event at all (no
 * onError to Dart, no collapse, no teardown). Compared by code so the plugin
 * also builds against SDKs that predate the type.
 */
internal const val LOAD_IN_PROGRESS_CODE = 3007
