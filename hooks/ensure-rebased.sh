#!/usr/bin/env bash
set -euo pipefail

base=""
for arg in "$@"; do
	case $arg in
	--branch=*) base=${arg#--branch=} ;;
	*)
		echo "Unknown argument: $arg" >&2
		exit 2
		;;
	esac
done
if [[ -z $base ]]; then
	echo "Missing --branch=<base branch>" >&2
	exit 2
fi

# Outside pre-push (a manual `prek run`), prek sets no push refs: check the current branch.
pushed=${PRE_COMMIT_TO_REF:-HEAD}
remote_ref=${PRE_COMMIT_REMOTE_BRANCH:-refs/heads/$(git rev-parse --abbrev-ref HEAD)}

if [[ $remote_ref != refs/heads/* || $remote_ref == "refs/heads/$base" ]]; then
	exit 0
fi

git fetch --quiet origin "$base"
if ! git merge-base --is-ancestor "origin/$base" "$pushed"; then
	echo "ERROR: ${remote_ref#refs/heads/} is not rebased on the latest origin/$base"
	echo "Run: git rebase origin/$base"
	exit 1
fi
echo "✓ ${remote_ref#refs/heads/} is up to date with origin/$base"
