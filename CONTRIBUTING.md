# Contributing to Vibra

Thanks for helping. Vibra is a small macOS menu bar app, so the rules below are
short. Most of them protect one promise: Vibra reads your agents' session files
on your Mac, stores nothing of its own, and makes no network request.

## Before you open an issue

- Check [Troubleshooting & limitations](docs/troubleshooting.md). Several
  gaps are known and written down there, such as jump-back inside tmux.
- For a wrong state (a session shown as `working` that is waiting on you, say),
  the per-agent guides in [docs/agents/](docs/agents/) say what evidence each
  state comes from.

**Never paste message content, prompts or transcripts into an issue.** The bug
form asks for `make probe` output, which prints project names, states, token
counts and models, not messages. Replace any project name you would rather not
share.

Security problems go to a private report, not a public issue: use **Report a
vulnerability** on the repository's Security tab.

## Building and testing

You need macOS 14 or later and Swift 6.1 or later. CI runs Swift 6.1.2 on
macOS 15, on both Apple Silicon and Intel, so code that only builds on a newer
toolchain fails there.

```sh
make build    # compile
make test     # run the suite
make probe    # run every adapter once against your real session files
make restart  # rebuild and relaunch the running copy
```

Run the tests with `make test`, **not** `swift test`. On a machine without
Xcode, `swift test` runs zero tests and still exits 0. `make test` fails unless
tests ran and the security canary was among them.

`make test` does not rebuild the app bundle. Before you check a change through
the app's CLI flags (`--query`, `--report`, `--wait-stats`), run `make app` so
you are not testing a stale binary.

More detail, including stable local signing so macOS permissions survive
rebuilds, is in [docs/development.md](docs/development.md).

## Pull requests

- **One purpose per PR**, with a [Conventional Commits](https://www.conventionalcommits.org/)
  title such as `fix(codex): ...` or `docs(readme): ...`.
- **Say how you verified it.** Name the tests you added and paste the
  `make test` summary line. For a UI or state change, say what you ran and what
  you saw, for example `make probe` output before and after.
- **Adapter changes need a fixture.** Agents change their on-disk formats
  without notice. Add a small, synthetic fixture under
  `Tests/VibraCoreTests/Fixtures/` that reproduces the record you handle, and
  never a real transcript.
- **No network, no storage.** A change that sends anything off the machine, or
  copies message text into Vibra's own files, will not be merged. A feature that
  needs either is a conversation for an issue first.
- **Keep the READMEs in step.** The README exists in English, 简体中文, 日本語
  and 한국어. If you change a user-facing claim in `README.md`, change it in the
  translations too, or say in the PR that a translation is pending.
  `tools/readme-anchors.sh` checks that key sections exist in all four.

## License

By contributing you agree that your contribution is licensed under the
[Apache License 2.0](LICENSE), the license of this project.
