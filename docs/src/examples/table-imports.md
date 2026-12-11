# Imported Tables

This canonical V1 example declares a CSV source inside `<data>` and renders it
through a reusable `<table data="...">` reference.

![V1 imported table example](../images/table-imports.svg)

Sources: [samples/table-imports.xml](samples/table-imports.xml) and
[samples/table-imports.csv](samples/table-imports.csv).
See [.xml Tables](../spec/tables.md) for reusable table data syntax.

```bash
vaws validate docs/src/examples/samples/table-imports.xml
vaws render docs/src/examples/samples/table-imports.xml \
  --format svg \
  -o output/table-imports.svg
```
