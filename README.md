# debian-packager-ai-plugin

A plugin for Claude Code and Codex that reviews, builds and lints Debian source
packages. It runs the `debian-packager` wormhole through the
[interstellar](https://github.com/talhaHavadar/interstellar) MCP gateway. Builds
run in a local container. The plugin adds three skills: `debian-package-review`,
`debian-package-build` and `sponsor-checklist`.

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

Inside Claude Code the same steps are `/plugin marketplace add` and `/plugin
install`. Restart Claude Code, then ask for a package review. No other step is
needed.

## Quickstart for Codex

```sh
codex plugin marketplace add /path/to/debian-packager-ai-plugin
codex plugin add debian-packager@debian-packager-ai
```

Restart Codex and ask for a package review. Codex does not expand a plugin path
variable in an MCP command, so the Codex manifest starts the launcher as
`./bin/debian-packager-mcp` with `cwd` set to `.`, which Codex resolves to the
plugin root.

## First start

- **First start:** the launcher downloads about 100 MB of binaries
  (interstellar, debian-packager and contained-debdev, checked against
  `SHA256SUMS`) and writes a default config with the `debian-unstable` builder.
  This took 6 to 8 seconds on a fast link. The launcher prints progress to
  stderr and keeps stdout clean for MCP.
- **First build:** the first call for a builder pulls its image, about 1 GB. The
  pull happens inside the tool call and can take several minutes.
- **Plugin update:** when the plugin pins newer versions, the launcher installs
  them on the next start. It never touches a config that exists, or an install
  made with `--from-source`.
- **Concurrent starts:** two sessions that start at once share one download.
- **Failure:** with no podman or docker, or with no network, the launcher exits
  with one line that names the problem and the `setup` and `doctor` commands.

Run `setup` yourself to choose builders, pull images ahead of time, or register
the server without the plugin system. It is optional.

## Timeouts

The Codex manifest sets `startup_timeout_sec` to 180 for the first-start
download and `tool_timeout_sec` to 10800 (three hours) for long sbuild runs.
`codex mcp get debian-packager` shows both values.

Claude Code has no per-server startup timeout. The first start took 5 to 8
seconds in testing, well inside the default. On a slow link, start Claude Code
with `MCP_TIMEOUT=<milliseconds>`. The plugin's `.mcp.json` sets `"timeout":
10800000` (three hours, in milliseconds) for tool calls. To change that limit
for every server, set `MCP_TOOL_TIMEOUT=<milliseconds>`.

Codex does not pass `XDG_*` variables to MCP servers, so the plugin uses the
default paths under your home directory there.

## Use a local model with Claude Code

The builds and checks run on your machine either way. Only the model needs a
server. Claude Code can use any server that speaks the Anthropic Messages API,
such as `llama-server` from llama.cpp. This setup was tested with
`unsloth/gemma-4-26B-A4B-it-GGUF:Q4_K_M` served by `llama-server`.

1. Start `llama-server` with your model and with tool calling enabled. Note its
   host and port.
2. Add this function to `~/.bashrc`, with your host, port and model name:

   ```sh
   claude-local() {
       ANTHROPIC_BASE_URL=http://<host>:<port> \
       ANTHROPIC_AUTH_TOKEN=dummy \
       ANTHROPIC_MODEL="<model>" \
       ANTHROPIC_DEFAULT_HAIKU_MODEL="<model>" \
       CLAUDE_CODE_AUTO_MODE_SERVER=0 \
       CLAUDE_CODE_AUTO_MODE_MODEL="<model>" \
       CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 \
       claude "$@"
   }
   ```

3. Run `claude-local`. Plain `claude` keeps your usual setup.

What the variables do:

- `ANTHROPIC_BASE_URL` points Claude Code at `llama-server`.
- `ANTHROPIC_AUTH_TOKEN` can be any value. `llama-server` only checks it when
  started with `--api-key`.
- `ANTHROPIC_MODEL` and `ANTHROPIC_DEFAULT_HAIKU_MODEL` send the main
  conversation and the small background tasks to the local model.
- `CLAUDE_CODE_AUTO_MODE_SERVER=0` and `CLAUDE_CODE_AUTO_MODE_MODEL` run the
  auto mode permission classifier on the local model.
- `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1` turns off telemetry and other
  calls the session does not need.

A smaller local model may follow the skills less closely than a hosted one. The
`review` output is the same whichever model reads it, so check the model's
findings against the step results.

## Setup, optional

Run setup to choose builders, to pull images before the first build, or to
install without the plugin system:

```sh
/path/to/debian-packager-ai-plugin/plugins/debian-packager/bin/debian-packager-ai setup
```

Register the launcher directly in either tool:

```sh
bin/debian-packager-ai register --harness claude
bin/debian-packager-ai register --harness codex
```

## Use a remote gateway

If an interstellar gateway already runs on another machine, point Claude Code
and Codex at it instead of installing anything locally:

```sh
bin/debian-packager-ai setup --remote http://build-host:8420/mcp
```

Setup checks that the gateway answers, saves the URL to
`~/.config/debian-packager-ai/remote-url`, and registers it as a user-scope
`debian-packager` HTTP server with `claude mcp add` and `codex mcp add`, for
whichever of the two is installed. Interactive `setup` asks the same question.
Restart the tool afterwards.

Things to know:

- The plugin is not edited, so plugin updates do not undo this. The plugin's
  own local server sees the saved URL and stays up as an empty placeholder
  with no tools. Its instructions tell the agent to use the remote
  `debian-packager` server. `/mcp` shows both, the placeholder with 0 tools.
- The remote server is registered by the setup command, not by the plugin.
  Removing the plugin does not remove it. Run `bin/debian-packager-ai
uninstall` first, or `claude mcp remove debian-packager` afterwards.
- `setup --local` removes the remote and goes back to the local gateway.
  `doctor` checks the remote and its registration.
- The remote machine needs the `debian-packager` and `contained-debdev`
  wormholes and its own builder targets. The plugin sends no credentials, so
  keep the gateway on a trusted network.

## What setup does

1. Checks for a container runtime, `curl` or `wget`, `tar` and `sha256sum`.
2. Downloads the versions pinned in `plugins/debian-packager/versions` and
   checks each download against the release `SHA256SUMS`.
3. Asks which builders to configure. The default is `debian-unstable`. The
   others are `ubuntu-resolute` and `ubuntu-devel`.
4. Writes the gateway config.
5. Pulls the builder images. This is the slow step.

Options: `--builders debian-unstable,ubuntu-devel`, `--yes` (no questions),
`--runtime podman|docker`, `--no-pull`, `--force` (replace a config you edited,
keeping a `.bak`).

To build the binaries from local checkouts instead of downloading, for
development:

```sh
bin/debian-packager-ai setup --from-source /path/to/interstellar /path/to/wormholes
```

Files, with the XDG variables honored:

| Path                                            | Content                                                                |
| ----------------------------------------------- | ---------------------------------------------------------------------- |
| `~/.local/share/debian-packager-ai/`            | `bin/interstellard`, `wormholes/`, the `contained` script, `installed` |
| `~/.config/debian-packager-ai/config.yaml`      | Gateway config with one target per builder                             |
| `~/.local/state/debian-packager-ai/audit.jsonl` | Audit log of every tool call                                           |

The `contained` script is written by the contained-debdev wormhole on the first
build, to `~/.local/share/debian-packager-ai/contained`. It needs no root.

## Updating

Claude Code:

```sh
claude plugin marketplace update debian-packager-ai
claude plugin update debian-packager@debian-packager-ai
```

Then restart Claude Code or run `/reload-plugins`.

Codex:

```sh
codex plugin marketplace upgrade debian-packager-ai
codex plugin add debian-packager@debian-packager-ai
```

Then restart Codex. New pinned binaries install on the next start.

## Releasing

Both tools key an installed plugin by the manifest `version`, so every release
must bump it. Run `scripts/release.sh X.Y.Z`. It sets the version in both
`plugin.json` files, commits "Release X.Y.Z" and creates the tag `vX.Y.Z`. It
then prints the push command: `git push origin main vX.Y.Z`. CI fails when the
two manifest versions differ.

## Pinned binary releases

Setup downloads three release assets, pinned in
`plugins/debian-packager/versions`:

- interstellar `vX.Y.Z`
- debian-packager `debian-packager@vX.Y.Z`
- contained-debdev `contained-debdev@vX.Y.Z`

To move to new releases, change `versions`. Nothing else needs to change. If a
pinned release has no binaries, setup stops and names the tag. Use
`--from-source` until the release exists.

## Commands

- `debian-packager-ai doctor` prints versions and paths, checks the runtime and
  images, and runs an MCP handshake against the launcher. It exits non-zero on
  any failure.
- `debian-packager-ai update` reinstalls the pinned binaries and pulls the
  configured images.
- `debian-packager-ai config` prints the config, audit log and install paths.
- `debian-packager-ai uninstall` removes the install. `--purge` also removes
  config and logs.

## Add a remote builder

Edit the config and uncomment the `build-box-ssh` and `remote-unstable` examples
at the end of the targets list. The container then runs on the remote host over
SSH, and the agent can pick `remote-unstable` as `builder_target`. Setup does
not replace an edited config unless you pass `--force`.

## Uninstall

```sh
debian-packager-ai uninstall --purge
claude plugin uninstall debian-packager@debian-packager-ai
codex plugin remove debian-packager@debian-packager-ai
```

Builder images stay in your container runtime. Remove them with `podman rmi
<image>`.

## Security notes

- The `contained` script runs builds in privileged containers. Treat the source
  you build as code you run.
- The gateway runs per session over stdio. It starts with the agent and exits
  with it. It opens no network port.
- Every tool call, allowed or denied, is appended to
  `~/.local/state/debian-packager-ai/audit.jsonl`.
- The default policy denies tools that run caller-supplied commands.
- `review` and `build_*` fetch sources over the network from the URLs the agent
  passes.

## Development

CI runs shellcheck, validates the manifests and skill frontmatter, and runs a
smoke test of setup and doctor. The smoke job builds from `main` of interstellar
and wormholes until releases exist. Set `INSTALL_MODE` to `release` in
`.github/workflows/ci.yml` to test the pinned releases. The smoke job skips
image pulls unless you start the workflow by hand with `pull_images` enabled.

## License

MIT. See [LICENSE](LICENSE).
