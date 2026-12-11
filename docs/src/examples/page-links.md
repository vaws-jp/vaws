# Cross-Frame Page Links

This example shows how a V1 connection becomes a page link when its endpoints
belong to different frames. The source endpoint is local to the declaring frame;
the destination uses `frame-id.endpoint-id`.

Default SVG export creates one file for each identified frame:

### `overview`

![Overview page with outgoing page links](../images/page-links-overview.svg)

### `service-detail`

![Service detail page with incoming page link](../images/page-links-service-detail.svg)

### `database-detail`

![Database detail page with incoming page link](../images/page-links-database-detail.svg)

The combined compatibility view uses the same source with `--combine-frames`:

![Cross-frame page links, combined compatibility view](../images/page-links.svg)

Source: [samples/page-links.xml](samples/page-links.xml).

See [Anchors and Bends](../reference/arrows/anchors-bends.md) and
[Frame and Containers](../reference/frames/frame-containers.md) for page-edge
terminal, anchor, and metadata-reservation rules.

```bash
vaws validate docs/src/examples/samples/page-links.xml
vaws render docs/src/examples/samples/page-links.xml --format svg -o output/page-links.svg
vaws render docs/src/examples/samples/page-links.xml --format svg --combine-frames -o output/page-links.svg
```

PPTX uses the same frame order as slides:

```bash
vaws render docs/src/examples/samples/page-links.xml --format pptx -o output/page-links.pptx
```
