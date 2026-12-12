package me.saffer.sill.android

import me.saffer.sill.core.WakeAddress
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.Inet4Address
import java.net.InetAddress
import java.net.InetSocketAddress
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertNull

class WakeOnLanTest {
    @Test fun acceptsUnicastMacAddressesInCommonFormats() {
        for (text in listOf(" 02:1a:2B:3c:4d:5E ", "02-1a-2B-3c-4d-5E", "021a2B3c4d5E")) {
            assertEquals("02:1A:2B:3C:4D:5E", WakeAddress.normalize(text))
        }
        for (text in listOf("00:00:00:00:00:00", "FF:FF:FF:FF:FF:FF", "01:00:5E:00:00:01",
            "02:1a-2b:3c-4d:5e", "192.168.1.100", "02:1a:2b:3c:4d", "021a2B3c4dZZ")) {
            assertNull(WakeAddress.normalize(text), text)
        }
    }

    @Test fun calculatesTheDirectedBroadcastFromThePrefix() {
        val wifi = InetAddress.getByName("192.168.19.42") as Inet4Address
        assertEquals("192.168.19.255", WakeOnLan.broadcast(wifi, 24)?.hostAddress)
        assertEquals("192.168.31.255", WakeOnLan.broadcast(wifi, 20)?.hostAddress)
        assertEquals("192.168.19.63", WakeOnLan.broadcast(wifi, 26)?.hostAddress)
        assertNull(WakeOnLan.broadcast(wifi, 31))
        assertNull(WakeOnLan.broadcast(wifi, 0))
    }

    @Test fun choosesOnlyTheSavedSubnetAndRefusesDuplicateNetworks() {
        val home = InetAddress.getByName("192.168.19.42") as Inet4Address
        val office = InetAddress.getByName("10.1.0.45") as Inet4Address
        val saved = WakeOnLan.subnet(home, 24)!!
        val other = WakeOnLan.subnet(office, 24)!!
        assertEquals("192.168.19.0/24", saved)
        assertEquals("192.168.16.0/20", WakeOnLan.subnet(home, 20))
        val links = listOf("ethernet" to other, "wifi" to saved)
        assertEquals("wifi" to saved, WakeOnLan.uniqueLink(links, saved, { it.second }, { it.first }))
        assertNull(WakeOnLan.uniqueLink(links, "172.16.1.0/24", { it.second }, { it.first }))
        assertNull(WakeOnLan.uniqueLink(links + ("another link" to saved), saved, { it.second }, { it.first }))
    }

    @Test fun sendsOneMagicPacketWithSixSyncBytesAndSixteenMacAddresses() {
        val loopback = InetAddress.getByName("127.0.0.1")
        DatagramSocket(InetSocketAddress(loopback, 0)).use { receiver ->
            receiver.soTimeout = 2_000
            DatagramSocket().use { sender ->
                WakeOnLan.send(sender, InetSocketAddress(loopback, receiver.localPort), "02:1A:2B:3C:4D:5E")
            }
            val packet = DatagramPacket(ByteArray(128), 128)
            receiver.receive(packet)
            val mac = byteArrayOf(0x02, 0x1a, 0x2b, 0x3c, 0x4d, 0x5e)
            val expected = ByteArray(6) { 0xff.toByte() } + List(16) { mac }.reduce(ByteArray::plus)
            assertEquals(102, packet.length)
            assertContentEquals(expected, packet.data.copyOf(packet.length))
        }
    }
}
