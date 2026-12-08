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

Pre-push. Finds the pull request open for the branch and prefixes its title with the emoji of the branch type, so `feat/billing` titled `billing: invoice PDF` becomes `🎁 billing: invoice PDF`. A title that repeats the type (`feat: …`, `fix(api): …`) is refused, the branch already says it. Without a pull request, or without the `gh` CLI signed in, it does nothing.

`--types` maps each branch type to its emoji. `--scopes` lists the types that also serve as a scope, so `deps: bump python` stays a valid title on a `deps/` branch:

```toml
hooks = [{ id = "pr-emoji", args = ["--types=feat:🎁,fix:🐛,deps:📦", "--scopes=deps"] }]
```

In a GitHub Actions `pull_request` job, pass the event's `PR_NUMBER` and `PR_TITLE` in the environment and run it with `prek run --stage pre-push pr-emoji`: it reads the pull request from there instead of `gh pr view`.
