---
name: debian-package-build
description: Build and check a Debian package in a container. Use when asked to build a source or binary package, run lintian, check a debian/watch file, or see build warnings for a Debian or Ubuntu package.
---

# Build and check a Debian package

This skill uses the `debian-packager` MCP tools: `debian-packager__build_source_package`, `debian-packager__build_binary_package`, `debian-packager__lint` and `debian-packager__check_watch`.

The tools can also come from a remote gateway that `debian-packager-ai setup --remote` registered as a separate MCP server named `debian-packager`. If the plugin's own server lists no tools, use that one.

If those tools are not available, the MCP server failed to start. The first start downloads the binaries, so a failure usually means no network, or no podman or docker. Tell the user to run `debian-packager-ai doctor`, or `debian-packager-ai setup` to install again. The server's error message has the full path of the command.

## First use

The first call for a builder pulls its container image, about 1 GB. It can take several minutes and runs once per builder. If a call is slow or its output mentions a pull, tell the user this is the one-time download. They can pull ahead of time, or pick other builders, with `debian-packager-ai setup`.

## Choose a builder

Every tool takes `builder_target`. Use the target the user names. Otherwise:
- `debian-unstable` for packages meant for Debian unstable or testing.
- `ubuntu-devel` or `ubuntu-resolute` for Ubuntu packages, matching the series in `debian/changelog`.
- Call `interstellar__status` to see which targets are configured. Do not suggest a target that is not listed. If the one you need is missing, tell the user to add it with `debian-packager-ai setup --builders`.

## Steps

1. `build_source_package` first. It shows whether the source tree builds into a valid source package. Read its output for errors before building further.
2. `build_binary_package` with the `distribution` and `arch` you want. State both in your report. A binary build can take many minutes.
3. `lint` the result. Without `binaries` it checks the source package. With `binaries` it also checks the built packages (`ppa:owner/name`, `archive`, `salsa`, or `local[:dist]`). Prefer `salsa` or `archive` over `local` when they apply, because `local` adds a full build.
4. Read `build_warnings` in the build output. Treat each warning as a finding to explain or fix, not as noise.
5. `check_watch` when the package has `debian/watch`. It reports whether uscan finds the upstream version.

## Report

- Say which builder, distribution and architecture you used.
- List errors first, then lintian errors and warnings, then build warnings.
- Quote the tag and file for each lintian item. Do not paraphrase a tag you have not seen in the output.
- Say what you did not run, such as binary lint, and why.
- For a full review of a package, use the `debian-package-review` skill instead.
