---
name: sponsor-checklist
description: Run the checks a sponsor does before uploading a sponsee's Debian package. Use when asked to sponsor, pre-check an upload, or confirm a package is ready for dput.
---

# Sponsor checklist

Run these checks before you upload someone else's package. Use `debian-packager__review` and the lookup tools for the technical checks and read the results. Do not repeat what the review already covers.

The tools can also come from a remote gateway that `debian-packager-ai setup --remote` registered as a separate MCP server named `debian-packager`. If the plugin's own server lists no tools, use that one.

If the `debian-packager` tools are not available, the MCP server failed to start. The first start downloads the binaries, so a failure usually means no network, or no podman or docker. Tell the user to run `debian-packager-ai doctor`, or `debian-packager-ai setup` to install again. The server's error message has the full path of the command.

## First use

The first call for a builder pulls its container image, about 1 GB. It can take several minutes and runs once per builder. If a call is slow or its output mentions a pull, tell the user this is the one-time download. They can pull ahead of time, or pick other builders, with `debian-packager-ai setup`.

## 1. Run the review

Call `debian-packager__review` as described in the `debian-package-review` skill. Use `binaries=salsa` when the package is on Salsa and its pipeline has run. This also tells you whether Salsa CI is green. Pass every `relay_to_user` message to the user verbatim.

## 2. Check what the review does not decide

Read `debian/changelog` and the `.changes` file if one exists.

- The distribution is `UNRELEASED` until the sponsor is ready, then the target suite (`unstable`, or the right Ubuntu series). A leftover `UNRELEASED` blocks the upload.
- The version is higher than the one in the archive. Check with `package_info`.
- The version has the right shape: a `-1` Debian revision for a new package, `~` or `+` suffixes only where they are needed.
- Every bug the upload fixes is closed with `Closes: #NNNNNN` in the changelog. An ITP bug is closed for a new package.
- The changelog entry says what changed, and the maintainer line matches the person who signs.

## 3. Licensing

Treat the review's `debian/copyright` and prescan steps as the source of truth. A new package or a new upstream version needs a clean answer here before anything else. A DFSG problem or an inaccurate `debian/copyright` stops the upload.

## 4. Quality gates

- Lintian is clean on the source and on the binaries. Every remaining tag has a justified override.
- `debian/watch` works. The review includes it, or call `check_watch`.
- A test exists: `debian/tests/` or autodep8 coverage. If neither, say so and ask whether the package genuinely cannot be tested.
- Salsa CI is green on the commit you will upload.
- `Standards-Version` is current. Confirm with `policy_lookup` before you say it is outdated.
- Dependencies exist in the target suite. Use `package_info` before you call one missing.

## 5. Upload

Before you upload, check the upload target in `~/.dput.cf`, or the defaults in `/etc/dput.cf`. For Debian the target is usually `ftp-master`, and the sponsor signs the `.changes` file with their own key. For a PPA the target is `ppa:owner/name`. Do not run `dput` yourself. Give the user the exact command and let them run it.

## Report

Answer ready or not ready first. Then list blockers, then anything that is fine to fix after upload. For each item say which check produced it and whether it is `checked`, `inferred` or `recalled`. Do not count `recalled` items as blockers until a tool confirms them.
