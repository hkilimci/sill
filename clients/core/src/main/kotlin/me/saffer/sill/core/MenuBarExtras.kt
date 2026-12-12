package me.saffer.sill.core

import java.util.UUID

/** The Mac's status items, distinct from the active application's menus. */
sealed class MenuBarAction(private val name: String, private val id: UUID? = null) {
    data object ListExtras : MenuBarAction("list")
    data class ReadMenu(val item: UUID) : MenuBarAction("menu", item)
    data class Press(val item: UUID) : MenuBarAction("press", item)
    data class OpenOnDesktop(val item: UUID) : MenuBarAction("openOnDesktop", item)
    data object ReturnToSource : MenuBarAction("returnToSource")

    internal fun toJson() = mapOf(name to if (id == null) emptyMap() else mapOf("_0" to id.toString()))
}

data class MenuBarRequest(val action: MenuBarAction, val token: UUID = UUID.randomUUID()) : WirePayload {
    override fun toJson() = mapOf("token" to token.toString(), "action" to action.toJson())
}

data class MenuBarExtra(val id: UUID, val name: String)
data class MenuBarCommand(val id: UUID, val title: String, val enabled: Boolean, val submenu: Boolean, val mark: String?)

sealed interface MenuBarContent {
    data class Extras(val items: List<MenuBarExtra>) : MenuBarContent
    data class Menu(val commands: List<MenuBarCommand>) : MenuBarContent
    data object DesktopRequired : MenuBarContent
    data class DesktopOpened(val canReturn: Boolean, val opened: Boolean) : MenuBarContent
    data object Done : MenuBarContent
    data class Unavailable(val message: String) : MenuBarContent
}

data class MenuBarReply(val token: UUID, val content: MenuBarContent) {
    companion object {
        fun fromJson(o: JsonObj): MenuBarReply {
            val body = o.reqObj("content")
            val kind = body.map.keys.singleOrNull() ?: throw JsonException("invalid menu bar reply")
            val value = body.reqObj(kind)
            val content = when (kind) {
                "extras" -> MenuBarContent.Extras(value.reqObjects("_0") { MenuBarExtra(it.uuid("id"), it.reqString("name")) })
                "menu" -> MenuBarContent.Menu(value.reqObjects("_0") {
                    MenuBarCommand(it.uuid("id"), it.reqString("title"), it.reqBool("enabled"), it.reqBool("submenu"), it.optString("mark"))
                })
                "desktopRequired" -> MenuBarContent.DesktopRequired
                "desktopOpened" -> MenuBarContent.DesktopOpened(value.reqBool("canReturn"), value.reqBool("opened"))
                "done" -> MenuBarContent.Done
                "unavailable" -> MenuBarContent.Unavailable(value.reqString("_0"))
                else -> throw JsonException("unknown menu bar reply")
            }
            return MenuBarReply(o.uuid("token"), content)
        }

        private fun JsonObj.uuid(key: String): UUID = try {
            UUID.fromString(reqString(key))
        } catch (_: IllegalArgumentException) {
            throw JsonException("invalid menu bar UUID")
        }
    }
}
