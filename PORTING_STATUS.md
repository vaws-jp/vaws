# vaws Implementation Status

## Implemented

- Basic XML DSL parsing and V1/V2 root validation (V2 is integrated into the V1 engine)
- `vaws init`, `validate`, `render`, and `version`
- Basic rectangles, ellipses, text, and horizontal/vertical layouts
- Individual SVG output and combined rendering for multiple frames
- Ports, ID-based connections, traffic arrows and line styles, and light/dark themes
- Basic AWS group frames and embedded service icons
- Item rendering with the 32px AWS Architecture service icon catalog
- Inline pipe tables and relative-path CSV/TSV imports
- Basic structural diffs by ID and SVG embedding for XML diagrams in Markdown
- Weighted rows/columns, direct lines, basic orthogonal connections, anchors, and line styles in the shared V1/V2 engine

## Planned

The original feature set is being ported to vaws incrementally. The main features not yet implemented are:

- Advanced positioning, dimensions, and spacing; grids and staggered layouts
- All port attributes, orthogonal routing, anchors, arrow styles, page links, and legends
- All AWS group decorations and category/resource/Tabler/Yamaha icon sets
- Project indexing, icon addition/registration, diagnostics, and detailed validation codes

Specifications and XML examples have been collected in `docs/src/` first.
Not all features described in the specifications are currently available.
