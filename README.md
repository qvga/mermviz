# Mermviz

Paste a Mermaid diagram (or Markdown that contains a ```` ```mermaid ```` block)
and view it in 3D. The diagram can be saved as a PNG file, either as the flat
2D diagram or as the 3D view that is on screen.

Parsing, layout, camera and rendering are written in [MoonBit](https://www.moonbitlang.com)
and compiled to WebAssembly (wasm-gc). The JavaScript in `web/app.js` only
forwards canvas calls, input events and the file download.

## Screenshots

The pictures show the bundled samples (`samples/*.mmd`) in the dark theme.

| 3D view, *Golden* arrangement, curved links | Flat 2D view of the same diagram |
| --- | --- |
| ![Flowchart in the 3D view](docs/screenshots/flowchart-3d.jpg) | ![Flowchart in the 2D view](docs/screenshots/flowchart-2d.jpg) |

| *Dense* arrangement, orthogonal links | *Layers* arrangement, straight links |
| --- | --- |
| ![Flowchart, dense arrangement with orthogonal links](docs/screenshots/flowchart-dense-orthogonal.jpg) | ![Flowchart, layers arrangement with straight links](docs/screenshots/flowchart-layers.jpg) |

| Mindmap | Sequence diagram |
| --- | --- |
| ![Mindmap in the 3D view](docs/screenshots/mindmap-3d.jpg) | ![Sequence diagram in the 3D view](docs/screenshots/sequence-3d.jpg) |

| Pie chart | XY chart |
| --- | --- |
| ![Pie chart in the 3D view](docs/screenshots/pie-3d.jpg) | ![XY chart in the 3D view](docs/screenshots/xychart-3d.jpg) |

## Use

Open `web/index.html` in a browser. No web server is needed: the wasm module
is embedded in `web/wasm.js`.

The browser must support WebAssembly GC and JS string builtins
(Chrome 131+, Firefox 134+, Safari 18.4+).

| Action | Mouse / touch |
| --- | --- |
| Rotate (3D) | drag |
| Pan | shift-drag or right-drag (3D), drag (2D), two fingers |
| Zoom | wheel or pinch |
| Reset view | double-click or **Reset view** |

- **3D / 2D** switches between the perspective view and the flat diagram.
- **Arrange** selects how flow diagrams are arranged in 3D:
  - *Golden*: children on a golden-angle spiral, as wide as the flat layout;
    38° field of view; center of mass on the golden-section line. A left to
    right or right to left diagram keeps the flat order across the flow and
    takes only its depths from the spiral.
  - *Dense*: a hierarchic flowchart layout, as diagram editors such as yEd
    use: ranks aligned along the flow, even spacing. A rank with more than
    three nodes is wrapped into several rows on a staggered grid, so it is
    about √n nodes wide instead of n; this also changes the 2D layout. In 3D
    each row is one step nearer. 24° field of view; the picture is centered
    in the free area; the home camera is the yaw and pitch that show the
    largest uncovered node area.
  - *Layers*: nodes keep their flat positions and each outermost subgraph is
    on its own depth plane (one plane per rank when there are no subgraphs).

  Charts and grid diagrams place their own nodes; for them only the camera
  of *Dense* differs.
- **Links** selects how the links of flow diagrams are drawn, in both views
  and in the exports: curved, straight, or right-angled with rounded corners.
  Charts and grid diagrams keep straight links (axes and data lines).
- **Depth** moves the nodes between the flat layout (0) and the spatial layout (1).
- **PNG 2D** saves the flat diagram at 1, 2 or 4 pixels per diagram unit.
- **PNG 3D** saves the current 3D view at 1, 2 or 4 times its on-screen size.
- **PNG size** (1×, 2×, 4×) sets the resolution of the saved file as described
  above. **Transparent PNG** leaves out the background fill in both exports.
  Both settings apply to the saved files only; the view on screen does not
  change.
- Images are limited to 8192 pixels on the longest side.

## Build

```sh
moon run scripts/build.mbtx   # builds the wasm, writes web/wasm.js and web/samples.js
moon test                     # runs all tests
```

`web/samples.js` is generated from `samples/*.mmd`.

## Supported diagram types

flowchart / graph, sequenceDiagram, classDiagram, stateDiagram, erDiagram,
requirementDiagram, C4 (Context, Container, Component, Dynamic, Deployment),
mindmap, timeline, journey, kanban, gitGraph, block, architecture, sankey,
pie, xychart, quadrantChart, gantt, radar, packet, treemap.

Every type is drawn with the same primitives (boxes, links, frames, text), so
the result is a readable rendering of the diagram's content, not a
pixel-for-pixel copy of Mermaid's own output. Known gaps:

- `zenuml` is not supported.
- Styling statements are skipped, except `style`, `classDef` and `class`
  colors (`fill`, `stroke`, `color`) in flowcharts.
- Sequence diagrams have no activation bars; `Note over A,B` sits in one column.
- ER links show cardinality as text in the label, not as crow's-foot markers.
- Gantt ignores `excludes`, `axisFormat` and `tickInterval`.
- Text cannot be rotated, so vertical axis titles are drawn horizontally.
- In flowcharts a link to a subgraph id creates a node with that id.

## How it works

```mermaid
flowchart LR
    text[Pasted text] --> extract[Extract mermaid block]
    extract --> parse{{Parser per diagram type}}
    parse --> scene[(Scene: nodes, links, groups)]
    scene --> layout[Layout: flat and spatial positions]
    layout --> render[Renderer]
    render --> view3[3D view]
    render --> view2[2D view]
    view3 & view2 --> png[PNG export]
```

| Package | Content |
| --- | --- |
| `mermaid/` | Scene model, source preprocessing, flowchart parser |
| `uml/`, `trees/`, `charts/` | Parsers for the other diagram types |
| `diagrams/` | Selects the parser from the first word of the source |
| `layout/` | Node sizes, layered layout, grid and absolute placement, 3D positions, curves |
| `app/` | Canvas bindings, colors, camera, renderer, input, exported functions |

Flow diagrams (flowchart, state, class, ...) use a layered layout for the flat
view. In the spatial view each node keeps its rank, and the children of a node
are placed around it on a golden-angle spiral; nodes turn to face the viewer.
In a horizontal flow (mindmap, `LR`, `RL`) nodes are wider than high, so two
nodes of one rank that differ only in depth would cover each other. There the
nodes keep their flat position across the flow, the spiral depths are limited
to half a rank step, and within a rank the lower node is the nearer one.
Charts and grid diagrams (pie, gantt, sequence, ...) are rigid objects that
use depth for data: slice and bar thickness, series in layers.

One renderer draws both views: the 2D view is the same scene with an
orthographic projection and without extrusion.

### Proportions

Lengths, type sizes, angles and colors come from the golden ratio φ:

- spacing scale 8, 13, 21, 34, 55, 89; type sizes 13, 16.5, 21 (steps of √φ);
- node boxes are widened to width = φ × height, long labels are wrapped toward it;
- line pitch is φ² × the x-height (φ × the x-height makes lines collide);
- sibling placement, floor dots and palette hues step by the golden angle (137.5°);
- palette colors are OKLCH with constant lightness and chroma;
- the camera has a 38° field of view and draws the diagram's center of mass
  on the lower golden-section line of the canvas;
- fog, shadow opacity and line width all fall off with 1 / distance;
- links are natural cubic splines or S-shaped Bézier curves; transitions use
  ease-out timing over 0.618 s.

## Visual style

- **Faces** are filled with a gradient from the upper to the lower edge; the
  hue turns by the same angle (about 32°) in every palette color. A sheen
  covers the upper half and the outline is brightest at the top.
- **Flow diagram nodes** glow in their own color in the dark theme and cast a
  soft shadow in the light theme. Chart and grid cells have neither, so
  neighboring cells stay sharp.
- **Links** of flow diagrams run from the color of their source node to the
  color of their target node. Arrow heads have a notched back, and a dot
  marks where a link leaves its node. Link labels are chips with a hairline
  border.
- **Floor**: under every node there is a soft shadow and a pool of light in
  the color of the node.
- **Background**: two wide, faint glows in the first two palette colors.
  They are left out of transparent PNG files.
- **Subgraphs** are tinted panels (2D) or tinted glass boxes (3D).
- A `style` or `classDef` fill from the diagram keeps its color and gets only
  a slightly darker lower edge.

## IntelliJ IDEA plugin

`idea-plugin/` is a plugin that shows the diagram of the current file in a
"3D Mermaid" tool window. It embeds the same page in the IDE's Chromium
browser (JCEF), so the wasm module runs unchanged.

- Mermaid files (`.mmd`, `.mermaid`) are shown as a whole. In Markdown files
  the `mermaid` block at the caret is shown, or the first block.
- The view updates 200 ms after an edit and follows the IDE's light or dark theme.
- **PNG 2D** and **PNG 3D** open the IDE's save dialog.
- Requires IntelliJ Platform 2026.2 or newer (JCEF is a bundled plugin since
  that version). IntelliJ IDEA 2026.3 bundles Chromium 150; the wasm module
  needs 131 or newer.

```sh
moon run scripts/build.mbtx          # in the project root: builds web/
cd idea-plugin
./gradlew buildPlugin                # downloads IntelliJ IDEA 2026.3
./gradlew buildPlugin -PideaLocalPath=/path/to/intellij-idea   # uses an installed IDE
./gradlew runIde                     # starts a sandbox IDE with the plugin
```

Install `idea-plugin/build/distributions/mermaid3d-idea-0.1.0.zip` with
*Settings → Plugins → ⚙ → Install Plugin from Disk*.
