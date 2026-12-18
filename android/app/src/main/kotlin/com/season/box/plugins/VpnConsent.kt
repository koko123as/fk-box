package com.season.box.plugins

import com.season.box.VpnConsentRequest

internal enum class VpnPreparation {
    GRANTED,
    SHOWN,
    UNAVAILABLE,

    /** The activity is behind another app, where the system would not show the dialog until it is back. */
    HIDDEN,
}

/**
 * One system VPN consent dialog at a time; its answer is for the request that opened it, and the
 * newest request that arrived meanwhile then asks the system itself. Main thread only.
 */
internal class VpnConsent(
    private val onHidden: (VpnConsentRequest) -> Unit = {},
    private val prepare: () -> VpnPreparation,
) {
    /** The request the dialog on screen answers; a withdrawn one still stands for that dialog. */
    private var asked: VpnConsentRequest? = null
    private var waiting: VpnConsentRequest? = null
    private var hidden: VpnConsentRequest? = null

    fun request(request: VpnConsentRequest) {
        if (!request.isLive) return
        if (asked != null) {
            waiting = request
            return
        }
        when (prepare()) {
            VpnPreparation.GRANTED -> request.settle(true)
            VpnPreparation.SHOWN -> asked = request
            VpnPreparation.UNAVAILABLE -> request.settle(false)
            VpnPreparation.HIDDEN -> {
                hidden?.takeIf { it !== request }?.settle(false)
                hidden = request
                onHidden(request)
            }
        }
    }

    fun onVisible() {
        hidden?.also { hidden = null }?.let(::request)
    }

    fun expire(request: VpnConsentRequest) {
        if (hidden !== request) return
        hidden = null
        request.settle(false)
    }

    fun onResult(granted: Boolean) {
        val answered = asked ?: return
        asked = null
        answered.settle(granted)
        waiting?.also { waiting = null }?.let(::request)
    }

    // The activity is going away, so nothing can be asked again.
    fun cancelAll() {
        val abandoned = listOfNotNull(asked, waiting, hidden)
        asked = null
        waiting = null
        hidden = null
        abandoned.forEach { it.settle(false) }
    }
}
