# swift-sexp maintenance

This package vendors a small number of Swift source files from upstream
`OpenSwiftUI` and `OpenGestures`. `UPSTREAM.md` is the single source of truth:
it lists every tracked repo, its last-synced commit, every vendored file, and
the adaptations applied to it.

`AGENT.md` is a symlink to this file so Codex reads the same instructions.

## Syncing from upstream

When the user asks you to **sync** / **update** / **re-pull upstream**:

1. **Parse the invocation.** The grammar is:

   ```
   sync ( <RepoKey> "=" <gitref> )*
   ```

   `<RepoKey>` must match the `Key` column in `UPSTREAM.md`'s
   *Upstream repositories* table. `<gitref>` is any valid git revision — branch
   name, tag, full or short sha, or a remote-qualified ref like
   `origin/feature-x`. Examples:

   - `sync`                                          → both repos to their
     default refs (latest `main`).
   - `sync OpenSwiftUI=main`                          → explicit but equivalent
     to the default for `OpenSwiftUI`; `OpenGestures` still gets latest `main`.
   - `sync OpenSwiftUI=6.5.4 OpenGestures=abc1234`    → tag, branch, or sha per
     repo.
   - `sync OpenGestures=origin/feature-branch`        → branch ref for one;
     `OpenSwiftUI` defaults to its default ref.

   Unknown `<RepoKey>`: stop and report — do not guess.

2. **Read `UPSTREAM.md`.** Cache the per-repo URLs, default refs, file
   mappings, and adaptation codes.

3. **Fetch each repo** that is in scope for this sync:

   ```
   git -C .repos/<Key> (clone <URL> .repos/<Key>  if absent)
   git -C .repos/<Key> fetch --all --prune
   git -C .repos/<Key> reset --hard
   git -C .repos/<Key> clean -fdx
   git -C .repos/<Key> checkout <resolved-ref>
   ```

   `<resolved-ref>` is the argument value if one was given, otherwise the
   *Default ref* column in `UPSTREAM.md`. Record the resolved sha via
   `git -C .repos/<Key> rev-parse HEAD`.

4. **Apply mappings.** For every row in `UPSTREAM.md`'s *File mappings* whose
   upstream repo is in scope for this sync:

   - Copy the upstream file to the local path.
   - Apply each listed *Adaptation code* literally. The codes are defined in
     `UPSTREAM.md` — do not improvise. If you encounter new upstream code
     (e.g., a new `package` declaration, a new import, a new test that relies
     on an upstream type not yet covered) that none of the existing codes
     address, **stop and ask the user**. Propose either a new adaptation code
     (with a one-line rule) or a structural change to the mapping. Do not
     silently broaden a code.

5. **Verify.**

   - `swift build` at the package root.
   - `swift test` at the package root.
   - `swift build --traits OpenSwiftUI` if the sync touched
     `CustomRecursiveStringConvertible.swift` or anything in the Color-resolved
     gated block.
   - If a build or test breaks, diagnose. Common causes: upstream introduced a
     new dependency; a `package` symbol you missed; a test assertion that
     depends on `_TestApp` or another stripped hook. Surface to the user
     before editing outside the mapping.

6. **Update `UPSTREAM.md`.** For each repo that was synced in this run, write
   the new sha into the *Last synced commit* column and today's `YYYY-MM-DD`
   into the *Last synced date* column. Do not touch other columns.

7. **Summarize.** Report to the user: (a) which repos were synced and to which
   shas, (b) which files changed, (c) any notable upstream drift (new
   `package` decls encountered, new imports, adaptation codes you would like
   to propose).

## Rules

- **Do not push.** Never `git push`, never open a PR on the user's behalf.
- **Do not commit** unless the user explicitly asks.
- **Do not edit** files outside the mapping during a sync, except
  `UPSTREAM.md` itself (sync-state columns only, unless adding a new mapping
  with approval).
- **Do not introduce adaptation codes silently.** Propose, wait for approval,
  then apply.
- **Platform scope.** The package must build on macOS and Linux with the
  default (no trait) configuration. With `--traits OpenSwiftUI`, it builds
  against the `OpenSwiftUI` dependency. A sync is not complete until both
  configurations build.

## Adding a new upstream file

1. Append a row to the *File mappings* section of `UPSTREAM.md`.
2. Use existing adaptation codes wherever possible. Only invent a new code,
   and add a row to the *Adaptation codes* table, when none of the existing
   codes cover the need. New codes need user approval.
3. Do the first copy + adaptation by hand. Then run the full `sync` procedure
   to confirm it is idempotent — a second sync at the same upstream sha
   should produce byte-identical output.
