package com.season.box.singbox

import android.annotation.TargetApi
import android.net.DnsResolver
import android.net.Network
import android.os.Build
import android.os.CancellationSignal
import android.system.ErrnoException
import io.nekohasekai.libbox.ExchangeContext
import io.nekohasekai.libbox.LocalDNSTransport
import java.net.InetAddress
import java.net.UnknownHostException
import java.util.concurrent.CancellationException
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executor

/** SFA's `LocalResolver`: sing-box's `local` DNS server asks the system resolver on the underlying network. */
internal class LocalResolver(private val defaultNetwork: () -> Network?) : LocalDNSTransport {
    override fun raw(): Boolean = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q

    @TargetApi(Build.VERSION_CODES.Q)
    override fun exchange(ctx: ExchangeContext, message: ByteArray) {
        val network = defaultNetwork() ?: error("missing default interface")
        await(ctx) { signal, done ->
            DnsResolver.getInstance().rawQuery(
                network,
                message,
                DnsResolver.FLAG_NO_RETRY,
                DIRECT,
                signal,
                object : DnsResolver.Callback<ByteArray> {
                    override fun onAnswer(answer: ByteArray, rcode: Int) {
                        if (rcode == 0) ctx.rawSuccess(answer) else ctx.errorCode(rcode)
                        done(null)
                    }

                    override fun onError(error: DnsResolver.DnsException) = done(ctx.errnoOf(error))
                },
            )
        }
    }

    override fun lookup(ctx: ExchangeContext, network: String, domain: String) {
        val defaultNetwork = defaultNetwork() ?: error("missing default interface")
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            val answer = try {
                defaultNetwork.getAllByName(domain)
            } catch (_: UnknownHostException) {
                ctx.errorCode(RCODE_NXDOMAIN)
                return
            }
            ctx.success(answer.mapNotNull { it.hostAddress }.joinToString("\n"))
            return
        }
        await(ctx) { signal, done ->
            val callback = object : DnsResolver.Callback<Collection<InetAddress>> {
                override fun onAnswer(answer: Collection<InetAddress>, rcode: Int) {
                    if (rcode == 0) {
                        ctx.success(answer.mapNotNull { it.hostAddress }.joinToString("\n"))
                    } else {
                        ctx.errorCode(rcode)
                    }
                    done(null)
                }

                override fun onError(error: DnsResolver.DnsException) = done(ctx.errnoOf(error))
            }
            val type = when {
                network.endsWith("4") -> DnsResolver.TYPE_A
                network.endsWith("6") -> DnsResolver.TYPE_AAAA
                else -> null
            }
            val resolver = DnsResolver.getInstance()
            if (type != null) {
                resolver.query(defaultNetwork, domain, type, DnsResolver.FLAG_NO_RETRY, DIRECT, signal, callback)
            } else {
                resolver.query(defaultNetwork, domain, DnsResolver.FLAG_NO_RETRY, DIRECT, signal, callback)
            }
        }
    }

    /** An errno answer is a DNS result for sing-box; any other resolver error fails the query. */
    @TargetApi(Build.VERSION_CODES.Q)
    private fun ExchangeContext.errnoOf(error: DnsResolver.DnsException): Exception? {
        val cause = error.cause as? ErrnoException ?: return error
        errnoCode(cause.errno)
        return null
    }

    private fun await(ctx: ExchangeContext, query: (CancellationSignal, (Exception?) -> Unit) -> Unit) {
        val finished = CountDownLatch(1)
        var failure: Exception? = null
        val done = { error: Exception? ->
            synchronized(finished) {
                if (finished.count > 0) {
                    failure = error
                    finished.countDown()
                }
            }
        }
        val signal = CancellationSignal()
        ctx.onCancel {
            signal.cancel()
            done(CancellationException())
        }
        query(signal, done)
        finished.await()
        failure?.let { throw it }
    }

    private companion object {
        const val RCODE_NXDOMAIN = 3
        val DIRECT = Executor { it.run() }
    }
}
