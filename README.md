# huks

Git hooks for [prek](https://prek.j178.dev).

## Usage

```toml
# prek.toml
default_install_hook_types = ["pre-commit", "pre-push"]

[[repos]]
repo = "https://github.com/s11d-hq/huks"
rev = "v1.10.0"
hooks = [{ id = "ensure-rebased", args = ["--branch=main"] }]
```

huks needs prek 0.4.13 or later: an older prek cannot read `language: mise` and rejects the whole manifest, even for the Git hooks.

The Git hooks (`ensure-rebased`, `branch-convention`) take their settings as `args`, with no default. Without `pre-push` in `default_install_hook_types`, `prek install` sets up only the pre-commit shim and push hooks never fire.

## Hooks

### `ensure-rebased`

Pre-push. Refuses to push a branch that does not sit on top of the latest `origin/<base branch>`. Pushes to the base branch itself and tags go through. `--branch` names the base branch:

```toml
hooks = [{ id = "ensure-rebased", args = ["--branch=main"] }]
```

### `branch-convention`

The branch reads `<type>/<description-in-kebab-case>`, and its pull request title carries the type's emoji. `--branch` names the base branch, which goes through, like a detached HEAD; `--types` maps each type to its emoji:

```toml
hooks = [{ id = "branch-convention", args = ["--branch=main", "--types=feat:🎁,fix:🐛,deps:📦"] }]
```

At commit, it checks the branch name. At push, it also finds the pull request open for the branch and prefixes its title with the emoji, so `feat/billing` titled `billing: invoice PDF` becomes `🎁 billing: invoice PDF`. A title in Conventional Commits form (`fix(api): …`, `feat!: …`) is refused, the branch already says the type; a bare `deps: …` reads as a scope and stays. Without a pull request, or without the `gh` CLI signed in, the title is left alone.

In a GitHub Actions `pull_request` job, it reads the pull request from the environment instead of `gh pr view` (see [In CI](#in-ci)). A branch outside `--types` fails it, Renovate's `renovate/` ones included: give Renovate a `branchPrefix` such as `deps/`.

### `rumdl`

Pre-commit, on Markdown. Runs [rumdl](https://github.com/rvben/rumdl) `check --fix`: fixes what it can, fails on what remains. Rules come from the repository's own rumdl config (`.rumdl.toml` or `[tool.rumdl]`). Add `stage_fixed = true` to commit the fixes along.

### `tombi-format`

Pre-commit, on TOML. Formats with [tombi](https://tombi-toml.github.io/tombi/), configured by the repository's `tombi.toml`.

### `shellint`

Pre-commit, on shell scripts, found by extension or shebang. Formats them with [shfmt](https://github.com/mvdan/sh) `--write`, styled by the repository's `.editorconfig`, then lints them with [ShellCheck](https://www.shellcheck.net), configured by its `.shellcheckrc`, down to style findings. Add `stage_fixed = true` to commit the formatting along.

### `yamllint`

Pre-commit, on YAML. Runs [yamllint](https://yamllint.readthedocs.io) with `--strict`, so a warning fails too. yamllint finds `.yamllint.yaml` at the root by itself; point elsewhere with `args = ["--config-file=.config/yamllint.yaml"]`.

### `arbitre`

Pre-commit, on GitHub Actions files. Runs [arbitre](https://arbitre.jdx.dev) on every workflow, composite action and `dependabot.yml` of the repository as soon as one changes, with ShellCheck on the scripts of `run:` steps. Rules come from the repository's `.github/arbitre.yaml`. Without one, the default profile also applies security and policy rules, such as actions pinned to a commit; `profile: correctness` keeps to mistakes.

## In CI

A commit made with `--no-verify`, or from a machine without the hooks installed, still has to pass them. The huks action runs them from a step of any job that checked the repository out. On a pull request it checks the files the pull request changes, on a push those of the last commit, and every file on any other event or when the hook config changes. A hook with no changed file to check is skipped, so the step needs no path filter in front of it:

```yaml
- uses: actions/checkout@v7
- uses: s11d-hq/huks@v1.10.0
  with:
    hooks: rumdl tombi-format shellint yamllint
```

`stage` runs another stage, such as the branch convention at push, which needs the event in the environment and the right to edit the title:

```yaml
permissions:
  pull-requests: write
steps:
  - uses: s11d-hq/huks@v1.10.0
    if: github.event_name == 'pull_request'
    env:
      GH_TOKEN: ${{ github.token }}
      PR_NUMBER: ${{ github.event.pull_request.number }}
      PR_TITLE: ${{ github.event.pull_request.title }}
    with:
      stage: pre-push
      hooks: branch-convention
```

The action installs prek, which fetches each hook's tools as it does locally, and caches them between runs. On a cache hit, the hooks run their binaries directly, without downloading anything. Leave `hooks` empty to run every hook of the stage, provided they all run on a bare runner: a `system` hook needs its tool installed first. prek stays on the `PATH` for the steps that follow.

## Versions

A repository that uses these hooks installs none of their tools. prek fetches rumdl, tombi, ShellCheck, shfmt and arbitre through [mise](https://mise.jdx.dev), downloading mise itself when the machine lacks it, and installs yamllint from `pyproject.toml` into a virtualenv of its own.

The versions are pinned here, in `.pre-commit-hooks.yaml` and `pyproject.toml`, and win over any the repository pins for the same tool. Renovate keeps them current, along with the prek version the action installs.

## Development

huks runs its own hooks from its last release (`prek.toml`). CI checks the working tree's manifest on huks itself with `prek try-repo .`, which also runs a change to a hook before it is committed:

```sh
prek try-repo . rumdl tombi-format shellint yamllint arbitre --all-files
```
