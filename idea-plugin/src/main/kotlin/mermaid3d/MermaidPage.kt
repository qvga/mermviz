package mermaid3d

/**
 * The diagram page as one HTML document.
 *
 * The page files are plugin resources, which the embedded browser cannot
 * load by URL, so the style sheet and the scripts are inlined.
 */
object MermaidPage {
    private val scripts = listOf("wasm.js", "samples.js", "app.js")

    fun html(): String {
        var page = resource("index.html")
            // Tells the page that a host supplies the source and saves files.
            .replace("<html lang=\"en\">", "<html lang=\"en\" data-embedded>")
            .replace("<link rel=\"stylesheet\" href=\"style.css\">", "<style>\n${resource("style.css")}\n</style>")
        for (script in scripts) {
            page = page.replace("<script src=\"$script\"></script>", "<script>\n${resource(script)}\n</script>")
        }
        return page
    }

    private fun resource(name: String): String {
        val stream = MermaidPage::class.java.getResourceAsStream("/web/$name")
            ?: error("Plugin resource /web/$name is missing. Build the page first: moon run scripts/build.mbtx")
        return stream.use { it.readBytes().toString(Charsets.UTF_8) }
    }
}
