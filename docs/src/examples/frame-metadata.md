# Frame Metadata Tags

This two-page example adds visible page metadata without drawing a frame outline.
It demonstrates automatic tag sizing, wrapped metadata rows, bottom metadata,
and page-link routing around metadata reservation strips.

### `aws-architecture`

![Top frame metadata with automatic widths](../images/frame-metadata-aws-architecture.svg)

### `release-notes`

![Bottom frame metadata with fixed widths](../images/frame-metadata-release-notes.svg)

Source: [samples/frame-metadata.xml](samples/frame-metadata.xml).

See [Frame and Containers](../reference/frames/frame-containers.md) and
[Frame Attributes](../reference/frames/attributes.md) for metadata defaults,
wrapping, row-gap behavior, and page-link safety rules.

```bash
vaws validate docs/src/examples/samples/frame-metadata.xml
vaws render docs/src/examples/samples/frame-metadata.xml --format svg -o output/frame-metadata.svg
```

PPTX preserves the same source order as slides:

```bash
vaws render docs/src/examples/samples/frame-metadata.xml --format pptx -o output/frame-metadata.pptx
```
