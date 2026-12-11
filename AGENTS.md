# AI Agent Instructions

## Project

`vaws` is a V-language Diagram-as-Code application for AWS architecture diagrams.
The source format is XML and the primary output is SVG.

## Repository Layout

- `cmd/`: CLI entry point.
- `internal/command/`: CLI commands and version reporting.
- `internal/controller/`: file and output coordination.
- `internal/usecase/`: rendering, validation, Markdown embedding, and diff flows.
- `internal/usecase/v1/engine/`: shared XML parsing and layout implementation.
- `internal/entity/`: document and renderer-neutral drawing models.
- `internal/repository/`: SVG output and resource lookup.
- `etc/vaws/`: embedded icon and group-style resources.
- `docs/src/`: specifications, examples, and documentation images.
- `test/unit/`: unit tests mirroring the `internal/` source hierarchy.
- `test/integration/`: CLI/render integration tests and fixtures.

V1 and V2 XML documents use the shared parser and rendering pipeline. Keep
version-specific parsing and layout behavior in that existing pipeline unless a
separate implementation is explicitly requested.

## Development

- Use V 0.4.12 or newer.
- `VERSION` is the application version source and must use `X.X.X` format.
  Keep the `v.mod` version in sync when changing it.
- Build with `make build`.
- Run unit and integration tests with `make test`.
- Format V code with `make fmt`.
- The CLI binary is written to `build/vaws`.

## Change Guidelines

- Follow the existing package boundaries and naming conventions.
- Keep tests under `test/`; mirror the product package hierarchy under
  `test/unit/`.
- Add or update tests when changing parsing, layout, resource lookup, or SVG
  rendering behavior.
- Preserve XML escaping and verify generated SVG output for rendering changes.
- Keep embedded resource paths aligned with files under `etc/vaws/`.
- Avoid adding dependencies or changing public CLI behavior unless required by
  the task.
- Do not overwrite or remove existing user data or generated artifacts unless
  the requested change requires it.
