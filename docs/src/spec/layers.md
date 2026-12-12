# Layers

A `<frame>` may divide its content into independent `<layer>` elements. Layers
share the frame coordinate space; a layer is a drawing-order and visibility
boundary, not a spatial container. Use a container when children need a
spatially nested layout.

```xml
<vaws version="2">
  <frame id="architecture" width="1280" height="720">
    <layer id="network" title="Network" z-index="10">
      <vpc id="vpc">
        <subnet id="public"/>
      </vpc>
    </layer>
    <layer id="resources" z-index="20" layout="horizontal">
      <item id="api" catalog="lambda"/>
      <item id="database" catalog="rds"/>
    </layer>
    <layer id="traffic" z-index="30" opacity="0.8">
      <connections>
        <connection id="api-to-db" src="api" dst="database"/>
      </connections>
    </layer>
  </frame>
</vaws>
```

`z-index` controls SVG group order; lower values render first. Layers with equal
values retain their XML order. A layer's `visible="false"` hides its rendered
content without removing it from layout or connection resolution. `opacity`
must be between `0` and `1`. `locked` is retained in the typed model for
editor-facing use; it does not affect the current renderer.

Each layer may set `layout`, `gap`, and `padding`. An explicit layer without a
layout inherits the frame's layout. Elements within a layer may set
`visible`, `opacity`, and `z-index`; element opacity combines with the layer
opacity. Element z-order is local to that layer. Connections may reference
elements and ports in any layer; endpoints are resolved across the complete
frame after layout.

A frame without explicit layers is normalized internally to one `default`
layer. If direct frame children and explicit layers are mixed, direct children
(including frame-level connections) form an implicit `default` layer with
z-index `0`. It precedes explicit layers when z-index values tie; explicit
layers retain their XML order for ties.

Layer nesting is not supported. Use containers for hierarchical groups. See
[Layout](layout.md) for spatial placement and [Connections](connections.md)
for endpoint and routing rules.
