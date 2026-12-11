# Tables

This example combines concise pipe rows with an explicit tagged row. Both are
normalized into the same V1 table model and rendered through the shared output
pipeline.

![V1 table example](../images/tables.svg)

Source: [samples/tables.xml](samples/tables.xml).
See [.xml Tables](../spec/tables.md) for the detailed table model.

```bash
vaws validate docs/src/examples/samples/tables.xml
vaws render docs/src/examples/samples/tables.xml \
  --format svg \
  -o output/tables.svg
```
