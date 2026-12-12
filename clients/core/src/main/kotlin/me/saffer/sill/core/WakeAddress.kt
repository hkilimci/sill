package me.saffer.sill.core

/** A unicast link-layer address used for Wake-on-LAN. */
object WakeAddress {
    private val delimited = Regex("[0-9a-fA-F]{2}([:-])[0-9a-fA-F]{2}(?:\\1[0-9a-fA-F]{2}){4}")
    private val compact = Regex("[0-9a-fA-F]{12}")

    fun normalize(input: String): String? {
        val text = input.trim()
        val digits = when {
            compact.matches(text) -> text
            delimited.matches(text) -> text.replace(":", "").replace("-", "")
            else -> return null
        }
        if (digits.all { it == '0' } || (digits.take(2).toInt(16) and 1) != 0) return null
        return digits.uppercase().chunked(2).joinToString(":")
    }
}
