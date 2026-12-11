# Subrosa Action

Check and test a Rust project with Subrosa. The action installs the signed `sr` release and caches build results between jobs. [Subrosa](https://github.com/rebasedinc/subrosa) · [GitHub Marketplace](https://github.com/marketplace/actions/subrosa-action)

```yaml
name: Rust CI
on: [push, pull_request]
permissions:
  contents: read
jobs:
  test:
    runs-on: ubuntu-24.04
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with:
          persist-credentials: false
      - uses: rebasedinc/subrosa-action@v0.1.0
```

The default command is `sr ci`. The action checks the signature, version, and source revision of Subrosa 0.1.0 before running it. [CLI release](https://github.com/rebasedinc/subrosa/releases/tag/subrosa-v0.1.0)

| Input | Default | Purpose |
| --- | --- | --- |
| `run` | `ci` | Pass arguments to `sr`, such as `ci --locked`. Separate arguments with spaces. |
| `version` | `0.1.0` | Select a signed CLI release. |
| `remote` | Environment variable `SUBROSA_REMOTE` | Configure the endpoint and public verifier for a shared build store. |
| `handoff` | `libraries` | Match one protected build to its signing job. Give each producer a distinct label. |
| `submit-dependencies` | `false` | Submit a dependency snapshot on default-branch pushes. This needs `contents: write`. |

To use a repository variable for the team store, set `remote: ${{ vars.SUBROSA_REMOTE }}` in the calling workflow.

Use the same action revision, CLI version, and `handoff` value for `build --release` and `store publish`.
For a matrix, use a label such as `${{ matrix.os }}` in both jobs. Give only the signing job the signing key.
The default CLI release shares libraries on macOS Arm64. Linux and Windows need a CLI release that supports their native libraries.

For scheduled dependency updates, call `.github/workflows/dependency-updates.yml` from this repository. Pin the action or reusable workflow to its full commit when your organization requires immutable references. [Subrosa CI guide](https://subrosa.sh/docs/guides/ci)
