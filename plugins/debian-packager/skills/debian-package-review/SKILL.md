---
name: debian-package-review
description: Review a Debian source package the way a Debian Developer would before sponsoring or accepting it. Use when asked to review, audit or check a Debian package, a debian/ directory, a Salsa repository or a Launchpad upload for policy, licensing and packaging problems.
---

# Review a Debian source package

This skill uses the `debian-packager` MCP tools. They run in a container on the user's machine and are named `debian-packager__review`, `debian-packager__policy_lookup`, `debian-packager__debhelper_at_compat` and `debian-packager__package_info`.

The tools can also come from a remote gateway that `debian-packager-ai setup --remote` registered as a separate MCP server named `debian-packager`. If the plugin's own server lists no tools, use that one.

If those tools are not available, the MCP server failed to start. The first start downloads the binaries, so a failure usually means no network, or no podman or docker. Tell the user to run `debian-packager-ai doctor`, or `debian-packager-ai setup` to install again. The server's error message has the full path of the command.

## First use

The first call for a builder pulls its container image, about 1 GB. It can take several minutes and runs once per builder. If a call is slow or its output mentions a pull, tell the user this is the one-time download. They can pull ahead of time, or pick other builders, with `debian-packager-ai setup`.

## Workflow

1. Pick `builder_target`. Use the target the user names. Otherwise use `debian-unstable` for Debian packages and the Ubuntu target for Ubuntu packages. Call `interstellar__status` if you need the list of configured targets.
2. Pick `binaries`. Binary checks need built packages, and the choice decides how they are obtained.
   - `salsa`: the package is on Salsa and its CI has run on the commit. Cheapest and best default.
   - `ppa:owner/name`: the package was uploaded to a Launchpad PPA.
   - `archive`: the version is already in the Debian archive.
   - `local` or `local:<dist>`: nothing else fits. This builds with sbuild on the builder. Tell the user it adds the full build time.
   - empty: source checks only. Say so in the report.
3. Call `debian-packager__review` with `source` (a git URL with an optional `@branch-or-tag`, or a path on the builder), `builder_target` and `binaries`.
4. Read `relay_to_user` first. Pass every message in it to the user verbatim, before anything else.
5. Read `failed_steps` and `warned_steps`, then the matching entries in `steps`. Follow each step's `agent_hint`.
6. Verify each finding with the tools below, grade it, and write the report.

## Verify before you report

- Citing Debian Policy: call `policy_lookup` and give the section number.
- Claiming debhelper should or does something at the package's compat level: call `debhelper_at_compat`.
- Calling a dependency missing: call `package_info`. It checks the archive, madison and NEW.
- Anything you cannot check with a tool is not a confirmed finding.

Tag every finding with one basis:
- `checked`: a tool or the review output showed it.
- `inferred`: you reasoned it from files you read.
- `recalled`: you remember it from training, with no tool or file behind it.

Move every `recalled` finding under "Not confirmed" unless a tool then verifies it.

## Grades

- Blocker: DFSG violation, missing or wrong licence, inaccurate `debian/copyright` for files built into binaries, a built file or minified code shipped without its source.
- Important: what a sponsor would require before upload.
- Minor: other policy violations and real bugs.

## Common false positives

Do not report these.
- Substvars omitted from `Depends` at compat 14 or higher.
- A supported, non-deprecated compat level that is below the newest.
- `override_dh_auto_test` that does not check `nocheck` at compat 13 or higher.
- A copyright-format `Files:` glob where `*` matches `/`. In that format `*` does match `/`.
- Files created by `debian/patches` that are covered by the `debian/*` stanza.
- Commas in `debian/tests/control`.
- `dist = DEP14` in `gbp.conf`.
- Style-only differences that `wrap-and-sort` would produce.
- A predicted build failure that the clean sbuild would not hit. Ask for `binaries=local` or `binaries=salsa` and read the real result.

## Report layout

1. Summary with two answers, each yes, no or unclear:
   - Licensing is DFSG-compliant and `debian/copyright` is accurate.
   - Packaging quality is acceptable.
2. Issues, ordered blocker, important, minor. For each give: files, evidence, problem, fix, basis.
3. Verified: what you confirmed and with which tool.
4. Not confirmed: recalled findings and open questions.
5. Proposed changes: a concrete list of edits to `debian/`, or a patch when the user asked for one.

Write findings in your own words. State the evidence, not a general rule.
