# vaws

A Diagram-as-Code tool for AWS architecture diagrams, written in V.

![A V monk with an AWS cloud in the background](docs/assets/vaws.png)

## Features

- Create an XML sample with `vaws init -o <directory>`.
- Validate XML syntax and basic dimensions with `vaws validate <input.xml>`.
- Output SVG with `vaws render <input.xml> --format svg`.
- Multiple frames, basic shapes, container layouts, AWS group frames, port/ID connections, and light/dark themes.
- Render `<item>` elements by catalog ID using AWS Architecture Icons.
- Search AWS service icons with `vaws icon search <query>`.
- Basic rendering of inline pipe tables and relative-path CSV/TSV imports.
- Generate SVG diffs for additions, removals, and changes by ID with `diff`.
- Convert fenced XML diagrams in Markdown to SVG and embed them with `render markdown`.
- Process V1/V2 XML profiles with a shared layout and rendering engine.

## Development

V 0.4.12 or later is required.
The application version is stored in `VERSION` in `X.X.X` format and embedded in the executable at build time.

```sh
make build
make test
./build/vaws help
./build/vaws version
./build/vaws validate docs/src/examples/samples/vaws-quick-start.xml
./build/vaws render docs/src/examples/samples/vaws-quick-start.xml -o output.svg
./build/vaws diff docs/src/examples/samples/diff-before.xml docs/src/examples/samples/diff-after.xml
./build/vaws render markdown docs/src/examples/samples/markdown-preview.md
./build/vaws icon search lambda
```

Run `make fmt` to format the V code.

## Logging

Logs are written to standard error by default. Set `VAWS_LOG_LEVEL` to `DEBUG`,
`INFO`, `WARN`, `ERROR`, or `FATAL`; set `VAWS_LOG_FORMAT=json` for structured
JSON logs. `VAWS_LOG_OUTPUT` can be `stderr`, `stdout`, or a file path.

## Documentation

See the [XML DSL specification](docs/src/spec/overview.md) and
[examples](docs/src/examples/index.md).
Features not yet implemented are listed in [`PORTING_STATUS.md`](PORTING_STATUS.md).
