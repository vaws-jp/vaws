# vaws

A declarative Diagram-as-Code engine written in V, with AWS architecture support.

![A V monk with an AWS cloud in the background](docs/assets/vaws.png)

## Features

- Create an XML sample with `vaws init -o <directory>`.
- Validate XML syntax and basic dimensions with `vaws validate <input.xml>`.
- Output SVG with `vaws render <input.xml> --format svg`, or native-shape PPTX
  with `vaws render <input.xml> --format pptx`.
- Multiple frames, basic shapes, container layouts, AWS group frames, port/ID connections, and light/dark themes.
- Render `<item>` elements by catalog ID using AWS Architecture Icons.
- Search AWS service icons with `vaws icon search <query>`.
- GFM Markdown tables (including alignment) and relative-path CSV/TSV imports.
- Generate SVG diffs for additions, removals, and changes by ID with `diff`.
- Convert fenced XML diagrams in Markdown to SVG and embed them with `render markdown`.
- Process V1/V2 XML profiles with a shared layout and rendering engine.
- PPTX exports one slide per frame. Diagram boxes, labels, and routed line
  segments are editable DrawingML shapes; AWS icon artwork remains SVG pictures.
- Inspect anchor allocation with `debug="true"` on a frame or `vaws render --debug`;
  use `--no-debug` to override a frame's debug attribute.
- Place an independently sized frame on fixed paper with XML `paper-size`,
  `orientation`, `horizontal-align`, and `vertical-align`. The render CLI also
  accepts `--paper-size`, `--orientation`, `--width`, and `--height` overrides.

## npm installation

Once published, install the CLI with Node.js 24+ and npm 11+:

```sh
npm install -g @vaws-jp/vaws
```

The package `bin` mapping installs the `vaws` command in npm's executable
directory (`$(npm prefix -g)/bin` for global installs). Ensure that directory is
on your shell's `PATH`; local installs expose the command through
`node_modules/.bin`.

The postinstall script downloads the matching GitHub Release binary for macOS,
Linux or Windows on x64 or arm64 and verifies its SHA-256 before installation.
Keep lifecycle scripts enabled, or run `npm rebuild -g @vaws-jp/vaws` after
enabling them. Set `VAWS_NPM_SKIP_DOWNLOAD=1` to skip the download.

In a Git checkout, automatic downloads are disabled to preserve local builds.
Run `npm run install:native` to install the matching release into `bin/native`,
then run `node bin/vaws.cjs version`. If the version has no release yet, set
`VAWS_NPM_RELEASE_TAG` to an existing release tag or build from source.
To stage a binary for another machine, use for example
`npm --os=linux --cpu=arm64 run install:native`. The launcher always selects
the binary for the running Node.js process.

## Development

V 0.5.3 or later is required. The current build and tests are verified with
upstream `weekly.2026.50` (the latest release checked for this change).
The application version is stored in `VERSION` in `X.X.X` format and embedded in the executable at build time.

```sh
make build
make test
./build/vaws help
./build/vaws version
./build/vaws validate docs/src/examples/samples/vaws-quick-start.xml
./build/vaws render docs/src/examples/samples/vaws-quick-start.xml -o output.svg
./build/vaws render docs/src/examples/samples/complex-hybrid-architecture-v2.xml --format pptx -o output.pptx
./build/vaws diff docs/src/examples/samples/diff-before.xml docs/src/examples/samples/diff-after.xml
./build/vaws render markdown docs/src/examples/samples/markdown-preview.md
./build/vaws icon search lambda
```

Run `make fmt` to format the V code.

## Settings

Application defaults are centralized in `etc/vaws/vaws.toml` and loaded by
`internal/config`. The file is read relative to the process working directory;
when it is unavailable, the embedded copy is used. Set `default_arrowhead_size`
to `"s"`, `"m"`, or `"l"` to choose the default SVG and PPTX arrowhead size.

## Logging

Logs are written to standard error by default. Set `VAWS_LOG_LEVEL` to `DEBUG`,
`INFO`, `WARN`, `ERROR`, or `FATAL`; set `VAWS_LOG_FORMAT=json` for structured
JSON logs. `VAWS_LOG_OUTPUT` can be `stderr`, `stdout`, or a file path.

## Documentation

Build the mdBook site with `mdbook-mermaid install docs && mdbook build docs`.
Pushing to `main` publishes it to
[GitHub Pages](https://vaws-jp.github.io/vaws/). See the [XML DSL
specification](docs/src/spec/overview.md), [examples](docs/src/examples/index.md),
and [internal architecture](docs/src/architecture/index.md).
