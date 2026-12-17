# Model ER Diagram

The diagram shows the current relationships between syntax, typed AST, shared
models, and the drawing plan. It is an ER-style view of V structs, not a
database schema. `Element` is a V sum type; exactly one element variant is
stored at a time.

```mermaid
erDiagram
    PARSED_DOCUMENT {
        Node syntax
        Document semantic
    }
    NODE {
        string tag
        map attributes
        string text
        NodeSegment segments
    }
    NODE_SEGMENT {
        NodeSegmentKind kind
        int child_index
        string content
    }
    DOCUMENT {
        Version version
        Theme theme
        Data data
    }
    DATA {
        map values
    }
    FRAME {
        ElementBase base
        Layout layout
    }
    LAYER {
        Identity identity
        Display display
        Layout layout
    }
    LAYOUT {
        LayoutKind kind
        Alignment align
        f64 gap
        Insets padding
        int columns
    }
    INSETS {
        f64 top
        f64 right
        f64 bottom
        f64 left
    }
    ELEMENT {
        string variant
    }
    CONTAINER {
        ElementBase base
        Layout layout
        ContainerKind kind
        string catalog_id
    }
    SHAPE {
        ElementBase base
        ShapeKind kind
    }
    ITEM {
        ElementBase base
        string catalog_id
    }
    TEXT {
        ElementBase base
        string content
    }
    IMAGE {
        ElementBase base
        string source
        ImageFit fit
    }
    TABLE {
        ElementBase base
        TableStyle table_style
    }
    COLUMN {
        Dimension width
        Alignment align
    }
    ROW {
        RowKind kind
        Dimension height
    }
    CELL {
        Identity identity
        ElementStyle style
        Layout layout
        int rowspan
        int colspan
    }
    PORT {
        ElementBase base
        Anchor anchor
    }
    CONNECTION {
        Identity identity
        Display display
        LineStyle style
        Routing routing
    }
    ENDPOINT {
        string element_id
        string port_id
        Anchor anchor
    }
    ELEMENT_BASE {
        Identity identity
        Geometry geometry
        ElementStyle style
        Display display
    }
    IDENTITY {
        string id
        string title
    }
    DISPLAY {
        int z_index
        bool visible
        bool locked
        f64 opacity
    }
    ELEMENT_STYLE {
        Paint paint
        Border border
        Typography typography
    }
    PAINT {
        string optional_fill
    }
    BORDER {
        string optional_color
        f64 width
        f64 radius
        StrokeKind kind
    }
    TYPOGRAPHY {
        string font_family
        f64 font_size
        string optional_color
        FontWeight weight
        Alignment align
    }
    TABLE_STYLE {
        ElementStyle header_style
        ElementStyle body_style
        Insets cell_padding
        bool striped
    }
    GEOMETRY {
        Point optional_position
        Point offset
        Size size
    }
    POINT {
        f64 x
        f64 y
    }
    SIZE {
        Dimension width
        Dimension height
    }
    DIMENSION {
        DimensionUnit unit
        f64 value
    }
    DRAW_PLAN {
        string id
        string theme
        f64 width
        f64 height
        f64 frame_x
        f64 frame_y
        f64 frame_width
        f64 frame_height
        string paper_size
        string orientation
    }
    DRAW_LAYER {
        Identity identity
        Display display
    }
    DRAW_OP {
        string kind
        string id
        string layer_id
        bool visible
        f64 opacity
        f64 x
        f64 y
        f64 width
        f64 height
    }

    PARSED_DOCUMENT ||--|| NODE : syntax
    PARSED_DOCUMENT ||--|| DOCUMENT : semantic
    NODE ||--o{ NODE : children
    NODE ||--o{ NODE_SEGMENT : mixed_content
    DOCUMENT ||--o{ FRAME : frames
    DOCUMENT ||--|| DATA : data
    FRAME ||--|{ LAYER : layers
    LAYER ||--o{ ELEMENT : children
    LAYER ||--o{ CONNECTION : connections
    FRAME ||--|| LAYOUT : embeds
    LAYER ||--|| LAYOUT : embeds
    ELEMENT ||--o| CONTAINER : variant
    ELEMENT ||--o| SHAPE : variant
    ELEMENT ||--o| ITEM : variant
    ELEMENT ||--o| TEXT : variant
    ELEMENT ||--o| IMAGE : variant
    ELEMENT ||--o| TABLE : variant
    ELEMENT ||--o| PORT : variant
    CONTAINER ||--o{ ELEMENT : children
    SHAPE ||--o{ PORT : ports
    TABLE ||--o{ COLUMN : columns
    TABLE ||--o{ ROW : rows
    TABLE ||--|| TABLE_STYLE : table_formatting
    TABLE_STYLE ||--o{ ELEMENT_STYLE : header_and_body_style
    TABLE_STYLE ||--|| INSETS : cell_padding
    ROW ||--o{ CELL : cells
    CELL ||--|| LAYOUT : embeds
    CELL ||--|| ELEMENT_STYLE : embeds
    CELL ||--o{ ELEMENT : children
    CONNECTION ||--|| ENDPOINT : source
    CONNECTION ||--|| ENDPOINT : target
    FRAME ||--|| ELEMENT_BASE : embeds
    ELEMENT_BASE ||--|| GEOMETRY : embeds
    ELEMENT_BASE ||--|| IDENTITY : embeds
    ELEMENT_BASE ||--|| DISPLAY : embeds
    ELEMENT_BASE ||--|| ELEMENT_STYLE : embeds
    GEOMETRY ||--|| SIZE : embeds
    GEOMETRY ||--|| POINT : offset
    SIZE ||--|| DIMENSION : width
    SIZE ||--|| DIMENSION : height
    LAYOUT ||--|| INSETS : padding
    ELEMENT_STYLE ||--|| PAINT : contains
    ELEMENT_STYLE ||--|| BORDER : contains
    ELEMENT_STYLE ||--|| TYPOGRAPHY : contains
    CONTAINER ||--|| ELEMENT_BASE : embeds
    CONTAINER ||--|| LAYOUT : embeds
    SHAPE ||--|| ELEMENT_BASE : embeds
    ITEM ||--|| ELEMENT_BASE : embeds
    TEXT ||--|| ELEMENT_BASE : embeds
    IMAGE ||--|| ELEMENT_BASE : embeds
    TABLE ||--|| ELEMENT_BASE : embeds
    PORT ||--|| ELEMENT_BASE : embeds
    CONNECTION ||--|| IDENTITY : embeds
    CONNECTION ||--|| DISPLAY : embeds
    DRAW_PLAN ||--|{ DRAW_LAYER : layers
    DRAW_PLAN ||--o{ DRAW_OP : flat_operations
    DRAW_LAYER ||--o{ DRAW_OP : layer_id
```

`Identity`, `Display`, `Point`, `Bounds`, `Dimension`, `Style`, `Layout`,
`LineStyle`, and related primitives are in `model/common`. XML-specific
composition and component variants are in `model/ast`.

## Request and response types

- Inputs: `request.RenderInput`, `request.DiffInput`, `request.MarkdownInput`.
- Internal operation inputs: `request.LayoutContext`,
  `request.ConnectionContext`, and `request.RouteContext`.
- Outputs: `response.RenderedSVG`, `response.RenderedPPTX`, `response.DiffImages`,
  `response.MarkdownResult`, `response.ProjectIndex`, `response.IconEntry`,
  and `response.Diagnostic`.

Request and response package boundaries are reflected in the function
signatures; their struct names do not duplicate `Request` or `Response`
suffixes.

Renderer-specific output models are grouped by format: `model/svg.Document`
holds serialized SVG, while `model/pptx.Presentation` contains native slide
shapes and `model/pptx.Package` contains the OPC parts written into the `.pptx`
ZIP container. Native slide shapes are projected from the shared
`model/common.Plan`; only AWS icon artwork is embedded as SVG pictures.

`Plan.ops` is the current flat operation source of truth. Each operation carries
`layer_id`; the SVG renderer groups operations by that ID and applies the
metadata from `Plan.layers`. Layer operations are not duplicated in the
`DrawLayer` model.

`Plan.width` and `Plan.height` are the output canvas dimensions. When fixed
paper is selected, `frame_width` and `frame_height` retain the independent
logical frame dimensions, while `frame_x` and `frame_y` record its placement.
The operations already contain those translated paper coordinates. PPTX uses
`paper_size` and `orientation` to select a presentation-wide physical slide
size; without fixed paper it retains the widescreen projection.
