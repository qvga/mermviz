package mermaid3d

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

class MermaidSourceTest {
    private val markdown = listOf(
        "# Notes",
        "```kotlin",
        "val ignored = 1",
        "```",
        "``` mermaid",
        "graph TD",
        "  A --> B",
        "```",
        "Text between the blocks.",
        "~~~mermaid",
        "pie",
        "  \"A\" : 1",
        "~~~",
    ).joinToString("\n")

    @Test
    fun `a mermaid file is used as a whole`() {
        assertEquals("graph TD\n A --> B", MermaidSource.select("graph TD\n A --> B", "mmd", 0))
    }

    @Test
    fun `an empty mermaid file gives no diagram`() {
        assertNull(MermaidSource.select("  \n", "mermaid", 0))
    }

    @Test
    fun `the block that contains the caret is selected`() {
        val caretInSecondBlock = markdown.indexOf("pie")
        assertEquals("pie\n  \"A\" : 1", MermaidSource.select(markdown, "md", caretInSecondBlock))
    }

    @Test
    fun `the first block is selected when the caret is outside all blocks`() {
        assertEquals("graph TD\n  A --> B", MermaidSource.select(markdown, "MD", 0))
    }

    @Test
    fun `a block without a closing fence ends at the end of the text`() {
        assertEquals("graph LR\n  A", MermaidSource.select("```mermaid\ngraph LR\n  A", "markdown", 0))
    }

    @Test
    fun `markdown without a mermaid block gives no diagram`() {
        assertNull(MermaidSource.select("# Title\n```js\nx\n```", "md", 0))
    }

    @Test
    fun `other file types give no diagram`() {
        assertNull(MermaidSource.select("graph TD", "kt", 0))
        assertFalse(MermaidSource.isSupported("kt"))
        assertTrue(MermaidSource.isSupported("mmd"))
    }
}
