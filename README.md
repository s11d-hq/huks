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
