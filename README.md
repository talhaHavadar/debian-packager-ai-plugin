# debian-packager-ai-plugin

A plugin for Claude Code and Codex that reviews, builds and lints Debian source packages. It runs the `debian-packager` wormhole through the [interstellar](https://github.com/talhaHavadar/interstellar) MCP gateway. Builds run in a local container. The plugin adds three skills: `debian-package-review`, `debian-package-build` and `sponsor-checklist`.

## Requirements

- Linux on amd64 or arm64.
- podman (preferred) or docker.
- About 1.1 GB of disk for each builder image.
- `curl` or `wget`, `tar` and `sha256sum`.

## Quickstart for Claude Code

```sh
claude plugin marketplace add /path/to/debian-packager-ai-plugin
claude plugin install debian-packager@debian-packager-ai
```

Inside Claude Code the same steps are `/plugin marketplace add` and `/plugin install`. Then run setup once:

```sh
/path/to/debian-packager-ai-plugin/plugins/debian-packager/bin/debian-packager-ai setup
```

If you forget, the MCP server prints the exact setup command with its full path when it fails to start. Restart Claude Code after setup.

## Quickstart for Codex

```sh
codex plugin marketplace add /path/to/debian-packager-ai-plugin
codex plugin add debian-packager@debian-packager-ai
/path/to/debian-packager-ai-plugin/plugins/debian-packager/bin/debian-packager-ai setup
```

Restart Codex after setup. Codex does not expand a plugin path variable in an MCP command, so the Codex manifest starts the launcher as `./bin/debian-packager-mcp` with `cwd` set to `.`, which Codex resolves to the plugin root.

## Without the plugin system

Run setup, then register the launcher directly:

```sh
bin/debian-packager-ai setup
bin/debian-packager-ai register --harness claude
bin/debian-packager-ai register --harness codex
```

## What setup does

1. Checks for a container runtime, `curl` or `wget`, `tar` and `sha256sum`.
2. Downloads the versions pinned in `plugins/debian-packager/versions` and checks each download against the release `SHA256SUMS`.
3. Asks which builders to configure. The default is `debian-unstable`. The others are `ubuntu-resolute` and `ubuntu-devel`.
4. Writes the gateway config.
5. Pulls the builder images. This is the slow step. The MCP server never pulls or downloads anything.

Options: `--builders debian-unstable,ubuntu-devel`, `--yes` (no questions), `--runtime podman|docker`, `--no-pull`, `--force` (replace a config you edited, keeping a `.bak`).

To build the binaries from local checkouts instead of downloading, for development:

```sh
bin/debian-packager-ai setup --from-source /path/to/interstellar /path/to/wormholes
```

Files, with the XDG variables honored:

| Path | Content |
| --- | --- |
| `~/.local/share/debian-packager-ai/` | `bin/interstellard`, `wormholes/`, the `contained` script, `installed` |
| `~/.config/debian-packager-ai/config.yaml` | Gateway config with one target per builder |
| `~/.local/state/debian-packager-ai/audit.jsonl` | Audit log of every tool call |

The `contained` script is written by the contained-debdev wormhole on the first build, to `~/.local/share/debian-packager-ai/contained`. It needs no root.

## Releases

Setup downloads three release assets, pinned in `plugins/debian-packager/versions`:

- interstellar `vX.Y.Z`
- debian-packager `debian-packager@vX.Y.Z`
- contained-debdev `contained-debdev@vX.Y.Z`

To move to new releases, change `versions`. Nothing else needs to change. If a pinned release has no binaries, setup stops and names the tag. Use `--from-source` until the release exists.

## Commands

- `debian-packager-ai doctor` prints versions and paths, checks the runtime and images, and runs an MCP handshake against the launcher. It exits non-zero on any failure.
- `debian-packager-ai update` reinstalls the pinned binaries and pulls the configured images.
- `debian-packager-ai config` prints the config, audit log and install paths.
- `debian-packager-ai uninstall` removes the install. `--purge` also removes config and logs.

## Add a remote builder

Edit the config and uncomment the `build-box-ssh` and `remote-unstable` examples at the end of the targets list. The container then runs on the remote host over SSH, and the agent can pick `remote-unstable` as `builder_target`. Setup does not replace an edited config unless you pass `--force`.

## Uninstall

```sh
debian-packager-ai uninstall --purge
claude plugin uninstall debian-packager@debian-packager-ai
codex plugin remove debian-packager@debian-packager-ai
```

Builder images stay in your container runtime. Remove them with `podman rmi <image>`.

## Security notes

- The `contained` script runs builds in privileged containers. Treat the source you build as code you run.
- The gateway runs per session over stdio. It starts with the agent and exits with it. It opens no network port.
- Every tool call, allowed or denied, is appended to `~/.local/state/debian-packager-ai/audit.jsonl`.
- The default policy denies tools that run caller-supplied commands.
- `review` and `build_*` fetch sources over the network from the URLs the agent passes.

## Development

CI runs shellcheck, validates the manifests and skill frontmatter, and runs a smoke test of setup and doctor. The smoke job builds from `main` of interstellar and wormholes until releases exist. Set `INSTALL_MODE` to `release` in `.github/workflows/ci.yml` to test the pinned releases. The smoke job skips image pulls unless you start the workflow by hand with `pull_images` enabled.

## License

MIT. See [LICENSE](LICENSE).
