# Relational Database

This example imports one reusable PostgreSQL-compatible schema in `<data>`,
projects it through a `<database>` component, and generates a relation from
the composite foreign key.

![V1 relational database example](../images/databases.svg)

Sources: [samples/databases.xml](samples/databases.xml) and
[samples/databases.sql](samples/databases.sql).
See [.xml Relational Databases](../spec/databases.md) for database and SQL
import syntax.

```bash
vaws validate docs/src/examples/samples/databases.xml
vaws render docs/src/examples/samples/databases.xml \
  --format svg \
  -o output/databases.svg
```
