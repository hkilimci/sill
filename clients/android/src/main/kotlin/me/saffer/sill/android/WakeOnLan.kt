package me.saffer.sill.android

import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import me.saffer.sill.core.WakeAddress
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.Inet4Address
import java.net.InetAddress
import java.net.InetSocketAddress

/** Wake packets go to the broadcast address of one local Wi-Fi or Ethernet link. */
internal object WakeOnLan {
    private const val PORT = 9

    fun magicPacket(address: String): ByteArray {
        val bytes = requireNotNull(WakeAddress.normalize(address)).split(':').map { it.toInt(16).toByte() }.toByteArray()
        return ByteArray(102) { index -> if (index < 6) 0xff.toByte() else bytes[(index - 6) % bytes.size] }
    }

    fun broadcast(source: Inet4Address, prefix: Int): Inet4Address? {
        if (prefix !in 1..30 || source.isAnyLocalAddress || source.isLoopbackAddress || source.isMulticastAddress) return null
        val address = source.address
        for (i in address.indices) {
            val hostBits = (8 * (i + 1) - prefix).coerceIn(0, 8)
            address[i] = (address[i].toInt() or ((1 shl hostBits) - 1)).toByte()
        }
        return InetAddress.getByAddress(address) as Inet4Address
    }

    /** Only the saved subnet may carry the packet, and only when its link is unambiguous. */
    fun wake(connectivity: ConnectivityManager, address: String, subnet: String): Boolean {
        val link = uniqueLink(links(connectivity), subnet, Link::subnet, Link::network) ?: return false
        DatagramSocket(InetSocketAddress(link.source, 0)).use { socket ->
            link.network.bindSocket(socket)
            send(socket, InetSocketAddress(link.broadcast, PORT), address)
        }
        return true
    }

    internal fun send(socket: DatagramSocket, target: InetSocketAddress, address: String) {
        socket.broadcast = true
        val bytes = magicPacket(address)
        socket.send(DatagramPacket(bytes, bytes.size, target))
    }

    fun subnet(source: Inet4Address, prefix: Int): String? {
        if (broadcast(source, prefix) == null) return null
        val address = source.address
        for (i in address.indices) {
            val hostBits = (8 * (i + 1) - prefix).coerceIn(0, 8)
            address[i] = (address[i].toInt() and ((1 shl hostBits) - 1).inv()).toByte()
        }
        return "${InetAddress.getByAddress(address).hostAddress}/$prefix"
    }

    internal fun <T> uniqueLink(links: List<T>, subnet: String, key: (T) -> String, network: (T) -> Any): T? =
        links.filter { key(it) == subnet }.distinctBy(network).singleOrNull()

    private data class Link(val network: Network, val source: Inet4Address, val broadcast: Inet4Address, val subnet: String)

    fun learnSubnet(connectivity: ConnectivityManager, localAddress: InetAddress): String? {
        val links = links(connectivity, localAddress)
        val network = links.map(Link::network).distinct().singleOrNull() ?: return null
        val selected = links.filter { it.network == network }
        val exact = selected.firstOrNull { it.source == localAddress }
        return exact?.subnet ?: selected.map(Link::subnet).distinct().singleOrNull()
    }

    fun setupSubnet(connectivity: ConnectivityManager): String? {
        val links = links(connectivity)
        return links.distinctBy { it.network to it.subnet }.singleOrNull()?.subnet
    }

    // The paired TCP socket's source address identifies the link even if the session used IPv6.
    @Suppress("DEPRECATION")
    private fun links(connectivity: ConnectivityManager, sourceOfSession: InetAddress? = null): List<Link> {
        return connectivity.allNetworks.flatMap { network ->
            val capabilities = connectivity.getNetworkCapabilities(network) ?: return@flatMap emptyList()
            val local = capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ||
                capabilities.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)
            if (!local || capabilities.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) return@flatMap emptyList()
            val addresses = connectivity.getLinkProperties(network)?.linkAddresses ?: return@flatMap emptyList()
            if (sourceOfSession != null && addresses.none { it.address == sourceOfSession }) return@flatMap emptyList()
            addresses.mapNotNull { link ->
                val source = link.address as? Inet4Address ?: return@mapNotNull null
                val broadcast = broadcast(source, link.prefixLength) ?: return@mapNotNull null
                val subnet = subnet(source, link.prefixLength) ?: return@mapNotNull null
                Link(network, source, broadcast, subnet)
            }
        }
    }
}
