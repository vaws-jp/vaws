# .xml Overview

`.xml` is an XML DSL for diagrams. The supported document root is a `<vaws>`
envelope containing document-wide data and identified frames.

```xml
<vaws version="1">
  <data>...</data>
  <frames gap="48">
    <frame id="overview" width="1440" height="900">...</frame>
    <frame id="detail" width="1440" height="900">...</frame>
  </frames>
</vaws>
```

Use `<vaws version="1">` or `<vaws version="2">`. Omitting the version
defaults to V1. Frame-level `version` is presentation metadata and does not
select the DSL version. V1 and V2 use a shared parser, layout engine, and
renderer.

V2 deliberately retains the concise V1 authoring profile. Existing
`<row>`/`<col>`, AWS group tags, numeric catalog items, ports, and
`<connections>` lower through the shared engine; V2 parameters such as `weight`,
explicit `padding`, and direct `<line>` tags use that same layout and renderer.

The root `version="1"` above selects the DSL. A non-empty `version` on an
identified `<frame>` identifies that page's visible content revision and does
not select another language. Page frames can also expose `title` and arbitrary
key/value entries in a configurable
[frame metadata band](layout.md#frame-metadata).

Important rules:

- Application defaults are centralized in `etc/vaws/vaws.toml` and loaded by
  `internal/config`. The file is read from the current working directory; the
  embedded copy is used when it is absent. `default_arrowhead_size` accepts
  `s`, `m`, or `l` for SVG and PPTX output.
- Layout coordinates use pixels. Frame `width` and `height` are independent of
  the optional fixed output paper. See [Frame](layout.md#frame) for paper
  placement, fit validation, XML-only alignment, and CLI overrides.
- An identified child frame is one SVG artifact by default.
  `--combine-frames` combines frames into one canvas.
- Set `debug="true"` on a `<frame>` to show anchor bounds and allocated/free
  connection points. `vaws render --debug` forces the overlay on and
  `--no-debug` forces it off; the VS Code preview has the same toggle.
- Frame metadata is page-owned decoration inset from the selected logical frame
  edge and both row ends by its resolved `row-gap` (4 pixels by default). The
  same value separates wrapped rows. Its full-width reservation strip still
  starts at the outer logical frame edge, excludes normal items, text, lines,
  and labels, and follows that page projection. It also supplies the inward
  normal inset for safe page-link terminals; a frame without metadata uses 4
  pixels instead.
- The origin is the upper-left of the rendered frame.
- Positive `x` extends right and positive `y` extends down.
- `vaws render <input.xml> --format svg|pptx` selects the output file type.
  SVG remains the default. PPTX exports one slide per identified frame;
  `--combine-frames` applies to SVG output only. When fixed paper is selected,
  PPTX uses that physical slide size, so every frame in one presentation must
  use the same paper size and orientation.
- PPTX uses an OOXML PresentationML package (ECMA-376 / ISO/IEC 29500) and
  represents diagram boxes, lines, and labels as editable DrawingML shapes.
  AWS service and group icon artwork remains embedded SVG pictures, using the
  Microsoft DrawingML SVG extension; older viewers may not display those icons.
- Connections may be direct children of `<frame>` or a `<layer>`, or inside a
  corresponding `<connections>` wrapper.
- AWS group tags, `<rectangle>`, and `<port>` require non-empty unique IDs so
  they can be referenced by connectors.

Unknown nested tags are a V1 extension point. A tag without layout children is
a generic rectangle-and-text leaf. A tag with layout children is a generic
group/container; an all-item child list uses the item grid. Unknown roots are
never treated this way.

V1 defines these validation behaviors: an empty `align` is omitted, malformed
`align` warns and keeps the default for unsupported components, and unknown
nested attributes are ignored. Invalid finite-number domains,
`overflow`, `layout`, connection sides/anchors/styles/arrowheads, and
render-option enums are errors. Recognized but unavailable modes report a
not-implemented error rather than silently changing mode.

The parser uses standard XML syntax. Escape special characters in attribute
values, for example `&amp;`. Use the documented lowercase spelling for tag names,
attribute names, and enum values; undocumented case or direction aliases are
not part of the frozen V1 profile.

For lookup tables, see the dedicated reference pages:

- [Layers](layers.md)
- [Icon Reference](../reference/icons/index.md)
- [Arrow Reference](../reference/arrows/index.md)
- [Frame and Border Reference](../reference/frames/index.md)
