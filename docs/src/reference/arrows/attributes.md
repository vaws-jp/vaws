# Arrow Attribute Reference

| Attribute | Values | Default |
|---|---|---|
| `kind` | `connection`, `route`, `traffic`, or omitted | normal connection |
| `parallel` | Positive integer | `1`; number of routes with distinct endpoint anchors |
| `color` | six-digit `#RRGGBB` | depends on `kind` |
| `stroke-width`, `width` | positive number | `1` |
| `stroke-style` | `solid`, `dashed`, `dotted` | `solid` |
| `start-arrowhead`, `end-arrowhead` | `none`, `arrow`, `triangle`, `stealth`, `diamond`, `oval`; routes permit only `none` | depends on `kind` |
| `arrowhead` | same as `end-arrowhead`; routes permit only `none` | alias |
| `arrowhead-size` | `s` (V1 only) | `s` |
| `src-side`, `dst-side` | `top`, `right`, `bottom`, `left` | automatic |
| `src-anchor`, `dst-anchor` | `side-1` through `side-5` | automatic |
| `src-frame-side`, `dst-frame-side` | cross-frame outer page side: `top`, `right`, `bottom`, `left`; terminal is drawn on its inward inset line | endpoint/automatic side |
| `src-frame-anchor`, `dst-frame-anchor` | cross-frame outer page-side tangent slot `side-1` through `side-5`; inward inset preserves that coordinate | endpoint/automatic position |
| `bends`, `points`, `via` | inline coordinate list | none |
| `grid` | positive number | router default |
| `scale`, `coordinate-scale` | positive number | `1` |

Anchor position aliases are `start=1`, `near=2`, `center=3`, `far=4`, and
`end=5`. Frame-side and frame-anchor attributes are valid only when the
resolved endpoints belong to different frames; they select the logical page
terminal independently from the item endpoint. The drawable terminal is inset
normally by the resolved metadata `row-gap`, or by 4 layout pixels when the
frame has no metadata. A zero `row-gap` retains the outer edge. The page-link
label's 4-pixel inward and tangent gaps are measured from that final terminal.

An invisible `<anchor>` object can provide a positioned endpoint with a custom
number of points per side. It is not drawn and does not obstruct routes; see
the [connection specification](../../spec/connections.md#invisible-anchor-objects).

A `<connections>` group inherits only non-empty `arrowhead-size`, `kind`,
`color`, `stroke-width`, `width`, `stroke-style`, `start-arrowhead`,
`end-arrowhead`, `arrowhead`, `scale`, `coordinate-scale`, and `grid` values.
Child values override them. Endpoints, sides, anchors, `parallel`, and
bend/point/via data are never inherited.

Unknown non-empty `kind`, `stroke-style`, and arrowhead values are validation
errors. V1 also rejects `arrowhead-size="m"` and `"l"` instead of silently
rendering them as small. After group defaults and child semantic aliases are
merged, an effective `kind="route"` rejects every non-`none` start or end
arrowhead; explicit `none` is valid.
