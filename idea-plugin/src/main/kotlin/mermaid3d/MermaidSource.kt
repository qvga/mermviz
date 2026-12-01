package mermaid3d

/** Selects the diagram text that the view shows for a file. */
object MermaidSource {
    private val mermaidExtensions = setOf("mmd", "mermaid")
    private val markdownExtensions = setOf("md", "markdown", "mdx")
    private val fenceMarkers = listOf("```", "~~~")

    /** A fenced `mermaid` block: where it is in the Markdown text, and its content. */
    data class Block(val start: Int, val end: Int, val body: String)

    fun isSupported(extension: String?): Boolean {
        val normalized = extension?.lowercase()
        return normalized in mermaidExtensions || normalized in markdownExtensions
    }

    /**
     * Returns the diagram source for a file, or null when there is none.
     *
     * A Mermaid file is used as a whole. In a Markdown file the `mermaid` block
     * that contains [caretOffset] is used, or the first block when the caret is
     * outside all blocks.
     */
    fun select(text: String, extension: String?, caretOffset: Int): String? =
        when (extension?.lowercase()) {
            in mermaidExtensions -> text.takeIf { it.isNotBlank() }
            in markdownExtensions -> {
                val blocks = mermaidBlocks(text)
                (blocks.firstOrNull { caretOffset in it.start..it.end } ?: blocks.firstOrNull())?.body
            }
            else -> null
        }

    /** All fenced `mermaid` blocks of a Markdown text, in document order. */
    fun mermaidBlocks(markdown: String): List<Block> {
        val blocks = mutableListOf<Block>()
        var openMarker: String? = null
        var blockStart = 0
        val body = mutableListOf<String>()
        var offset = 0
        for (line in markdown.split("\n")) {
            val trimmed = line.trim()
            val marker = openMarker
            if (marker == null) {
                openMarker = fenceMarkers.firstOrNull { opensMermaidBlock(trimmed, it) }
                if (openMarker != null) {
                    blockStart = offset
                    body.clear()
                }
            } else if (trimmed.startsWith(marker)) {
                blocks += Block(blockStart, offset + line.length, body.joinToString("\n"))
                openMarker = null
            } else {
                body += line
            }
            offset += line.length + 1
        }
        // A block that is still being typed has no closing fence yet.
        if (openMarker != null) {
            blocks += Block(blockStart, markdown.length, body.joinToString("\n"))
        }
        return blocks
    }

    private fun opensMermaidBlock(trimmedLine: String, marker: String): Boolean =
        trimmedLine.startsWith(marker) &&
            trimmedLine.removePrefix(marker).trim(' ', '\t', '`', '~', '{', '}', '.').equals("mermaid", ignoreCase = true)
}
