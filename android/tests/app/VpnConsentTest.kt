package com.season.box.plugins

import com.season.box.VpnConsentRequest
import org.junit.Assert.assertEquals
import org.junit.Test

private class Answers {
    val list = mutableListOf<Boolean>()
    val request = VpnConsentRequest { list += it }
}

class VpnConsentTest {
    private var preparation = VpnPreparation.SHOWN
    private var prepares = 0

    private val consent = VpnConsent {
        prepares++
        preparation
    }

    @Test
    fun `a request withdrawn before the main thread runs it shows no dialog`() {
        val withdrawn = Answers()
        withdrawn.request.settle(false)

        consent.request(withdrawn.request)

        assertEquals(0, prepares)
        assertEquals(listOf(false), withdrawn.list)
    }

    @Test
    fun `a denial of the dialog is not the answer of the request that waited for it`() {
        val first = Answers()
        val second = Answers()

        consent.request(first.request)
        first.request.settle(false)
        consent.request(second.request)
        assertEquals(1, prepares)
        consent.onResult(false)

        assertEquals(2, prepares)
        assertEquals(emptyList<Boolean>(), second.list)

        consent.onResult(true)

        assertEquals(listOf(false), first.list)
        assertEquals(listOf(true), second.list)
    }

    @Test
    fun `a request that waited is granted by its own prepare once consent was given`() {
        val first = Answers()
        val second = Answers()

        consent.request(first.request)
        first.request.settle(false)
        consent.request(second.request)
        preparation = VpnPreparation.GRANTED
        consent.onResult(true)

        assertEquals(2, prepares)
        assertEquals(listOf(true), second.list)
    }

    @Test
    fun `a dialog abandoned with its activity refuses the request waiting for it`() {
        val first = Answers()
        val second = Answers()
        consent.request(first.request)
        first.request.settle(false)
        consent.request(second.request)

        consent.cancelAll()

        assertEquals(1, prepares)
        assertEquals(listOf(false), second.list)
    }

    @Test
    fun `a withdrawn request that arrives late does not displace the live one`() {
        val withdrawn = Answers()
        val newest = Answers()
        withdrawn.request.settle(false)

        consent.request(newest.request)
        consent.request(withdrawn.request)
        consent.onResult(true)

        assertEquals(listOf(true), newest.list)
    }

    @Test
    fun `a request after the dialog was answered shows it again`() {
        consent.request(Answers().request)
        consent.onResult(false)

        consent.request(Answers().request)

        assertEquals(2, prepares)
    }

    @Test
    fun `a dialog abandoned with its activity no longer holds later requests`() {
        val first = Answers()
        consent.request(first.request)
        consent.cancelAll()

        consent.request(Answers().request)

        assertEquals(listOf(false), first.list)
        assertEquals(2, prepares)
    }

    /** One system prepare: consent granted meanwhile is a grant, not a dialog that failed to open. */
    @Test
    fun `consent the system already has is granted with a single prepare`() {
        preparation = VpnPreparation.GRANTED
        val request = Answers()

        consent.request(request.request)

        assertEquals(1, prepares)
        assertEquals(listOf(true), request.list)
    }

    @Test
    fun `without an activity the request is refused`() {
        preparation = VpnPreparation.UNAVAILABLE
        val request = Answers()

        consent.request(request.request)

        assertEquals(listOf(false), request.list)
    }

    @Test
    fun `a request from behind another app waits for the activity instead of opening the dialog`() {
        val hidden = mutableListOf<VpnConsentRequest>()
        val behind = VpnConsent(onHidden = { hidden += it }) {
            prepares++
            preparation
        }
        preparation = VpnPreparation.HIDDEN
        val request = Answers()

        behind.request(request.request)
        preparation = VpnPreparation.GRANTED
        behind.onVisible()

        assertEquals(listOf(request.request), hidden)
        assertEquals(2, prepares)
        assertEquals(listOf(true), request.list)
    }

    @Test
    fun `a request whose activity never comes forward is refused once it expires`() {
        val behind = VpnConsent(onHidden = {}) { VpnPreparation.HIDDEN }
        val request = Answers()

        behind.request(request.request)
        behind.expire(request.request)
        behind.onVisible()

        assertEquals(listOf(false), request.list)
    }

    @Test
    fun `an expiry of a request a newer one replaced leaves the newer one waiting`() {
        val behind = VpnConsent(onHidden = {}) { VpnPreparation.HIDDEN }
        val first = Answers()
        val second = Answers()

        behind.request(first.request)
        behind.request(second.request)
        behind.expire(first.request)

        assertEquals(listOf(false), first.list)
        assertEquals(emptyList<Boolean>(), second.list)
        behind.cancelAll()
        assertEquals(listOf(false), second.list)
    }
}
