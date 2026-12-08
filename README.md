# huks

Git hooks for [prek](https://prek.j178.dev) and [pre-commit](https://pre-commit.com).

## Usage

```toml
# prek.toml
default_install_hook_types = ["pre-commit", "pre-push"]

[[repos]]
repo = "https://github.com/s11d-hq/huks"
rev = "v1.0.0"
hooks = [{ id = "ensure-rebased" }]
```

Without `pre-push` in `default_install_hook_types`, `prek install` sets up only the pre-commit shim and push hooks never fire.

## Hooks

### `ensure-rebased`

Pre-push. Refuses to push a branch that does not sit on top of the latest `origin/main`. Pushes to the base branch itself and tags go through.

The base branch defaults to `main`; set another one with `--branch`:

```toml
hooks = [{ id = "ensure-rebased", args = ["--branch=master"] }]
```

### `branch-convention`

Pre-commit. Refuses a commit on a branch that does not read `<type>/<description-in-kebab-case>`. The base branch (`--branch`, default `main`) and a detached HEAD go through.

The types default to the Conventional Commits set; list your own with `--types`:

```toml
hooks = [{ id = "branch-convention", args = ["--types=feat,fix,chore,docs"] }]
```

### `pr-emoji`

Pre-push. Finds the pull request open for the branch and prefixes its title with the emoji of the branch type, so `feat/billing` titled `billing: invoice PDF` becomes `🎁 billing: invoice PDF`. A title in Conventional Commits form (`fix(api): …`, `feat!: …`) is refused, the branch already says the type; a bare `deps: …` reads as a scope and stays. Without a pull request, or without the `gh` CLI signed in, it does nothing.

`--types` maps each branch type to its emoji:

```toml
hooks = [{ id = "pr-emoji", args = ["--types=feat:🎁,fix:🐛,deps:📦"] }]
```

In a GitHub Actions `pull_request` job, pass the event's `PR_NUMBER` and `PR_TITLE` in the environment and run it with `prek run --stage pre-push pr-emoji`: it reads the pull request from there instead of `gh pr view`.

### `rumdl`

Pre-commit, on Markdown. Runs [rumdl](https://github.com/rvben/rumdl) `check --fix`: fixes what it can, fails on what remains. Rules come from the repository's own rumdl config (`.rumdl.toml` or `[tool.rumdl]`). Add `stage_fixed = true` to commit the fixes along.

### `tombi-format`

Pre-commit, on TOML. Formats with [tombi](https://tombi-toml.github.io/tombi/), configured by the repository's `tombi.toml`.

### `shellcheck`

Pre-commit, on shell scripts, found by extension or shebang. Runs [ShellCheck](https://www.shellcheck.net); rules come from the repository's `.shellcheckrc`, and `args` adds flags such as `--severity=style`.

### `shfmt`

Pre-commit, on shell scripts. Formats with [shfmt](https://github.com/mvdan/sh) `--write`, styled by the repository's `.editorconfig`. Add `stage_fixed = true` to commit the formatting along.

### `yamllint`

Pre-commit, on YAML. Runs [yamllint](https://yamllint.readthedocs.io) with `--strict`, so a warning fails too. yamllint finds `.yamllint.yaml` at the root by itself; point elsewhere with `args = ["--config-file=.config/yamllint.yaml"]`.

## In CI

A commit made with `--no-verify`, or from a machine without the hooks installed, still has to pass them. The huks action runs them on every file, from a step of any job that checked the repository out:

```yaml
- uses: actions/checkout@v7
- uses: s11d-hq/huks@v1.6.0
  with:
    hooks: rumdl tombi-format shellcheck shfmt yamllint
```

The action installs prek, which fetches each hook's tools as it does locally, and caches them between runs. Leave `hooks` empty to run every pre-commit hook, provided they all run on a bare runner: a `system` hook needs its tool installed first. prek stays on the `PATH` for the steps that follow.

## Versions

A repository that uses these hooks installs none of their tools. prek fetches rumdl, tombi, ShellCheck and shfmt through [mise](https://mise.jdx.dev), downloading mise itself when the machine lacks it, and installs yamllint from `pyproject.toml` into a virtualenv of its own.

The versions are pinned here, in `.pre-commit-hooks.yaml` and `pyproject.toml`, and win over any the repository pins for the same tool. Renovate keeps them current, along with the prek version the action installs.
