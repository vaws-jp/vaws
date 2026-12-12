# Documentation

The documentation is built with mdBook. Mermaid diagrams are rendered by the
`mdbook-mermaid` preprocessor.

For the first deployment, set the repository's **Settings → Pages → Build and
deployment → Source** to **GitHub Actions**.

Install the tools if needed:

```sh
cargo install mdbook
cargo install mdbook-mermaid
```

The checked-in `docs/book.toml` and `mermaid-init.js` were initialized with
`mdbook-mermaid install docs`; `mermaid-init.js` is kept in Git with the
diagram zoom controls. `mermaid.min.js` is generated locally by the installer
and ignored by Git.

```sh
mdbook-mermaid install docs
mdbook build docs
```

Third-party documentation asset notices are in
[`THIRD_PARTY_LICENSES.md`](THIRD_PARTY_LICENSES.md).
