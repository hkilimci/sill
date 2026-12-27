package me.saffer.sill.android

import android.app.Activity
import android.app.AlertDialog
import android.content.DialogInterface
import android.os.Handler
import android.widget.ArrayAdapter
import android.widget.ListView
import android.widget.Toast
import me.saffer.sill.core.MenuBarAction
import me.saffer.sill.core.MenuBarContent
import me.saffer.sill.core.MenuBarReply
import me.saffer.sill.core.MenuBarRequest
import java.util.UUID

/** One request at a time. Item IDs belong to the Mac's menu snapshot for this session. */
internal class MenuBarExtrasDialog(
    private val activity: Activity,
    private val handler: Handler,
    private val send: (MenuBarRequest) -> Boolean,
    private val onDesktop: (canReturn: Boolean) -> Unit,
    private val onReturn: () -> Unit,
) {
    private data class Row(val title: String, val choose: (() -> Unit)? = null)
    private data class Page(val title: String, val rows: List<Row>)
    private data class Pending(val token: UUID, val complete: (MenuBarContent) -> Unit)

    private var dialog: AlertDialog? = null
    private lateinit var list: ListView
    private val pages = mutableListOf<Page>()
    private var pending: Pending? = null
    private val timeout = Runnable {
        pending?.let { receive(MenuBarReply(it.token, MenuBarContent.Unavailable("The Mac did not answer. Try again."))) }
    }

    fun open() {
        if (dialog != null) return
        list = ListView(activity)
        val window = AlertDialog.Builder(activity)
            .setTitle("Menu Bar")
            .setView(list)
            .setNegativeButton("Close", null)
            .setNeutralButton("Back", null)
            .create()
        window.setOnDismissListener {
            if (dialog === window) {
                dialog = null
                pages.clear()
            }
        }
        dialog = window
        window.show()
        window.getButton(DialogInterface.BUTTON_NEUTRAL).setOnClickListener {
            if (pages.size > 1) {
                pages.removeAt(pages.lastIndex)
                render(pages.last())
            }
        }
        load("Menu Bar", MenuBarAction.ListExtras)
    }

    fun receive(reply: MenuBarReply) {
        val request = pending ?: return
        if (reply.token != request.token) return
        pending = null
        handler.removeCallbacks(timeout)
        request.complete(reply.content)
    }

    fun returnToSource() {
        request(MenuBarAction.ReturnToSource) { content ->
            when (content) {
                MenuBarContent.Done -> onReturn()
                is MenuBarContent.Unavailable -> message(content.message)
                else -> message("The Mac could not return to the previous view.")
            }
        }
    }

    fun close() {
        handler.removeCallbacks(timeout)
        pending = null
        dialog?.dismiss()
        dialog = null
        pages.clear()
    }

    private fun load(title: String, action: MenuBarAction, root: UUID? = null) {
        val window = dialog ?: return
        render(Page(title, listOf(Row("Reading the Mac’s menu…"))), loading = true)
        request(action) { content ->
            if (content is MenuBarContent.DesktopOpened) {
                window.dismiss()
                onDesktop(content.canReturn)
                if (!content.opened) message("Tap the item’s icon on the Mac desktop to open it.")
                return@request
            }
            if (dialog !== window) return@request
            val rows = when (content) {
                is MenuBarContent.Extras -> content.items.map { item ->
                    Row(item.name) { load(item.name, MenuBarAction.ReadMenu(item.id), item.id) }
                }.ifEmpty { listOf(Row("No menu bar items found.")) }
                is MenuBarContent.Menu -> content.commands.map { command ->
                    val label = listOfNotNull(command.mark, command.title).joinToString(" ") +
                        if (command.submenu) " ›" else ""
                    val choose: (() -> Unit)? = if (command.enabled) {
                        {
                            val next = if (command.submenu) MenuBarAction.ReadMenu(command.id) else MenuBarAction.Press(command.id)
                            load(command.title, next, root)
                        }
                    } else null
                    Row(label, choose)
                }
                MenuBarContent.DesktopRequired -> listOfNotNull(
                    Row("This item opens on the Mac desktop."),
                    root?.let { Row("Open on Desktop") { load(title, MenuBarAction.OpenOnDesktop(it), it) } },
                )
                MenuBarContent.Done -> {
                    window.dismiss()
                    return@request
                }
                is MenuBarContent.Unavailable -> listOf(Row(content.message))
                is MenuBarContent.DesktopOpened -> return@request
            }
            val page = Page(title, rows)
            pages.add(page)
            render(page)
        }
    }

    private fun request(action: MenuBarAction, complete: (MenuBarContent) -> Unit) {
        if (pending != null) {
            complete(MenuBarContent.Unavailable("A Menu Bar request is already in progress."))
            return
        }
        val request = MenuBarRequest(action)
        if (!send(request)) {
            complete(MenuBarContent.Unavailable("This Mac does not offer Menu Bar access."))
            return
        }
        pending = Pending(request.token, complete)
        handler.postDelayed(timeout, 8_000)
    }

    private fun render(page: Page, loading: Boolean = false) {
        val window = dialog ?: return
        window.setTitle(page.title)
        window.getButton(DialogInterface.BUTTON_NEUTRAL).isEnabled = !loading && pages.size > 1
        list.adapter = object : ArrayAdapter<String>(activity, android.R.layout.simple_list_item_1, page.rows.map { it.title }) {
            override fun areAllItemsEnabled() = false
            override fun isEnabled(position: Int) = page.rows[position].choose != null
        }
        list.setOnItemClickListener { _, _, position, _ -> page.rows[position].choose?.invoke() }
    }

    private fun message(text: String) = Toast.makeText(activity, text, Toast.LENGTH_LONG).show()
}
