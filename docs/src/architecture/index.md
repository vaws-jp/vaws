# Internal Architecture

This page describes the implemented package boundaries and runtime path. The
shared parser and layout engine feed both SVG and PPTX output; the current
layout input is still the syntax tree rather than the typed AST.

## Runtime flow

```mermaid
flowchart TD
    CLI["CLI"] --> Controller["Controller"]
    Controller --> Usecase["Render / Diff / Markdown Usecase"]
    Usecase --> Request["entity/request input"]
    Request --> Engine["V1 Engine"]

    XML["XML Source"] --> XmlParser["encoding.xml"]
    XmlParser --> Raw["model.ast.Node"]
    Raw --> Analyzer["Semantic Analyzer"]
    Analyzer --> Parsed["model.ast.ParsedDocument"]
    Parsed --> Syntax["syntax: Node"]
    Parsed --> Semantic["semantic: Document"]
    Semantic --> Validator["AST ID / enum / value checks"]

    Syntax --> Import["CSV / TSV import normalization"]
    Import --> Layout["Existing spatial layout and routing"]
    Layout --> Plan["model.common.Plan"]
    Plan --> DrawLayers["model.common.DrawLayer metadata"]
    Plan --> LegacyOps["flat model.common.DrawOp (string kind + layer_id)"]
    DrawLayers --> SVG["SVG Repository / Renderer"]
    LegacyOps --> SVG
    SVG --> SVGDocument["model.svg.Document"]
    SVGDocument --> SVGResponse["response.RenderedSVG"]
    Plan --> PPTXModel["model.pptx Presentation / native Shapes"]
    PPTXModel --> PPTX["PPTX Repository / OPC package"]
    PPTX --> PPTXResponse["response.RenderedPPTX"]
    SVGResponse --> Controller["Controller"]
    PPTXResponse --> Controller

    Markdown["Markdown or CDATA table content"] --> MdParser["x.markdown GFM AST"]
    MdParser --> Table["model.ast.Table"]
    CSV["CSV / TSV"] --> CsvParser["encoding.csv"]
    CsvParser --> TableLayout["Shared table layout"]
    Table --> TableLayout
    TableLayout --> Plan
```

`ParsedDocument` explicitly holds both the syntax tree and its semantic
projection. The current layout engine still consumes the syntax tree; the
semantic `Document` is not yet the single layout source of truth. This is a
known migration boundary rather than a completed Scene Graph pipeline.

## Package responsibilities

| Package | Contents |
|---|---|
| `internal/config` | Loads application settings from `etc/vaws/vaws.toml` (with an embedded fallback) and provides the logger and asset catalog. |
| `internal/entity/model/common` | Reusable geometry, styles, identity/display, assets, and drawing-plan models. This package is independent of request/response and can be imported by every layer. |
| `internal/entity/model/svg` | SVG document model returned by the SVG renderer. |
| `internal/entity/model/pptx` | Presentation, slide, editable DrawingML shape, icon-picture, and OPC package-part models for PPTX output. |
| `internal/entity/model/ast` | XML syntax nodes and the typed document/frame/layer/element/table/connection model. AST models may use `common`. |
| `internal/entity/request` | Function inputs and short-lived operation contexts. Request types may use `ast` and `common`. |
| `internal/entity/response` | Function outputs such as rendered SVGs, diagnostics, project indexes, and diff/Markdown results. |
| `internal/usecase` | Coordinates parsing, validation, layout, rendering, Markdown embedding, and diff operations. |
| `internal/repository/common` | Shared draw ordering/text layout helpers, icon catalog access, and project indexing. |
| `internal/repository/svg` | SVG document serialization. |
| `internal/repository/pptx` | PresentationML/OPC package generation with native DrawingML shapes. |

SVG and PPTX repositories receive the same typed settings from `config.Configuration`.
The shared engine uses these settings for layout, routing, and output sizing.

Dependency direction is `ast → common`, `request → ast/common`, and
`response → common` where required. `common` has no dependency on higher-level
packages. Controllers and use cases exchange the dedicated request/response
types instead of treating every value as a generic entity.

## Current limits

- `model.common.DrawOp` remains a generic structure with a string `kind`.
- PPTX uses editable DrawingML shapes for diagram geometry and text. AWS icon
  artwork remains embedded SVG pictures.
- The typed AST exists, but layout and connection routing still operate on
  syntax `Node` values.
- A resolved Scene Graph and typed Drawing IR have not been implemented.
- `MarkdownContext` is private to the Markdown use case; its mutable parser
  state is not exposed as a request.

See the [model relationship diagram](model.md) and [Layer specification](../spec/layers.md).
