<p align="center">
    <img src="https://raw.githubusercontent.com/burnlang/burn/master/assets/logo.svg" alt="Burn logo" width="128">
</p>

# Set up Burn

A GitHub Action that installs the [Burn](https://github.com/burnlang/burn) toolchain (`burn`, `burni`, `burnc`,
`burn-lsp`, `bvm` and `burnfmt`) and puts it on `PATH`, so that the rest of the job can build, test and run Burn
programs.

```yaml
- uses: burnlang/action-runner@v1
- run: burn test
- run: burn build
```

## Inputs

| Input | Default | What it does |
| --- | --- | --- |
| `version` | `latest` | `latest` for the newest stable release, a release such as `26.1.0-experimental-9`, or a branch, tag or commit of burnlang/burn to build from source, such as `master` |
| `cache` | `true` | keep the toolchain in the Actions cache, so that later runs skip the download or the build |
| `token` | `${{ github.token }}` | the token used to ask GitHub for the releases of burnlang/burn |

A release is downloaded and checked against its `SHA256SUMS`. When the release has no build for the runner, or
`version` names a branch, tag or commit, Burn is built from source, which takes about a minute and needs only the C
compiler every runner has; the result is cached by commit. Building from source works on Linux and macOS; on Windows
the action needs a release that includes `burn-windows-x86_64.zip`.

## Outputs

| Output | What it is |
| --- | --- |
| `version` | what `burn --version` reports, such as `26.1.0-experimental-9` |
| `path` | the folder the toolchain is in; its `bin` folder is on `PATH` |
| `source` | `release` or `source` |
| `cache-hit` | whether the toolchain came from the cache |

## Examples

Test a project on every operating system:

```yaml
name: CI
on: [push, pull_request]

jobs:
  test:
    strategy:
      matrix:
        os: [ubuntu-latest, macos-latest]
    runs-on: ${{ matrix.os }}
    steps:
      - uses: actions/checkout@v4
      - uses: burnlang/action-runner@v1
      - run: burn fmt --check src
      - run: burn check
      - run: burn test
      - run: burn build
```

Follow the newest Burn from its `master` branch:

```yaml
      - uses: burnlang/action-runner@v1
        with:
          version: master
```

Use the version in a later step:

```yaml
      - uses: burnlang/action-runner@v1
        id: burn
      - run: echo "Built with Burn ${{ steps.burn.outputs.version }}"
```

## License

GNU General Public License v3.0; see [LICENSE](LICENSE).
