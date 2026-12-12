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
- `internal/entity/model/ast/`: XML syntax/semantic document types.
- `internal/entity/model/common/`: reusable cross-layer primitives and drawing models.
- `internal/entity/request/`: function input and processing-context structs.
- `internal/entity/response/`: function output structs.
- `internal/repository/`: SVG output and resource lookup.
- `etc/vaws/`: embedded icon and group-style resources.
- `docs/src/`: specifications, examples, and documentation images.
- `test/unit/`: unit tests mirroring the `internal/` source hierarchy.
- `test/integration/`: CLI/render integration tests and fixtures.

V1 and V2 XML documents use the shared parser and rendering pipeline. Keep
version-specific parsing and layout behavior in that existing pipeline unless a
separate implementation is explicitly requested.

## Development

- Use V 0.5.3 or newer; the current latest-version verification uses upstream
  `weekly.2026.50`.
- `VERSION` is the application version source and must use `X.X.X` format.
  Keep the `v.mod` version in sync when changing it.
- Build with `make build`.
- Run unit and integration tests with `make test`.
- Format V code with `make fmt`.
- The CLI binary is written to `build/vaws`.

## Architecture and Naming Conventions

- Behavior-bearing layers should expose interfaces and keep their concrete
  implementation structs private. Use interface types for dependencies between
  layers; keep pure data entities as structs.
- Inject configuration and required layer dependencies through constructors.
  Name project constructors and initializers with the `init_` prefix; do not
  introduce project-defined `new_` constructors.
- Models in `internal/entity/model/common/` are shared across layers;
  `internal/entity/model/ast/` contains XML document structures and may depend
  on common models, never on request/response or higher-level interfaces.
  Put function inputs and processing contexts in `internal/entity/request/`,
  and function outputs in `internal/entity/response/`. Define one struct per
  file.
- Name implementation structs in `UPPER_SNAKE_CASE`.
- Name every method and function receiver `rcvr`.
- Keep `pub` declarations limited to symbols required across module boundaries
  or by public interfaces.

## Logging and Message Codes

- Obtain loggers through configuration and use logger methods such as
  `logger.debug`, `logger.info`, `logger.warn`, and `logger.error`; do not add
  `log_*` helper functions.
- Pass the message-code string directly to the logger. The logger resolves its
  message from `mcodes` in `internal/global/mcode.v`; callers should not look
  up the message map themselves.
- Derive message-code prefixes from the initials of the module/directory
  hierarchy, source file name, and function name. For example,
  `internal/controller/diff.v` function `diff_files` uses the `ICDDF` prefix.
- Append a four-digit sequence beginning at `0001`, incrementing as needed to
  keep codes unique for a prefix. When adding or moving a log call, update both
  the call site and its `mcodes` entry.

## Change Guidelines

- Follow the existing package boundaries and naming conventions.
- Keep tests under `test/`; mirror the product package hierarchy under
  `test/unit/`.
- Add or update tests when changing parsing, layout, resource lookup, or SVG
  rendering behavior.
- When changing `docs/src`, sync the affected Markdown pages into the adjacent
  `vaws-vscode-extension/docs/vaws` corpus and verify its documentation RAG
  retrieval tests (`test/docs-rag-index.test.ts`).
- Preserve XML escaping and verify generated SVG output for rendering changes.
- Keep embedded resource paths aligned with files under `etc/vaws/`.
- Avoid adding dependencies or changing public CLI behavior unless required by
  the task.
- Do not overwrite or remove existing user data or generated artifacts unless
  the requested change requires it.
- Commit each cohesive change in a small, focused commit; keep unrelated work
  in separate commits. Do not push unless explicitly requested.
