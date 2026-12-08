#!/usr/bin/env bash
set -euo pipefail

base=main
types=feat,fix,chore,docs,style,refactor,perf,test,build,ci
for arg in "$@"; do
	case $arg in
	--branch=*) base=${arg#--branch=} ;;
	--types=*) types=${arg#--types=} ;;
	*)
		echo "Unknown argument: $arg" >&2
		exit 2
		;;
	esac
done

branch=$(git rev-parse --abbrev-ref HEAD)
# A detached HEAD (mid-rebase, bisect) carries no branch name to check.
if [[ $branch == "$base" || $branch == HEAD ]]; then
	exit 0
fi

if [[ ! $branch =~ ^(${types//,/|})/[a-z0-9][a-z0-9-]+$ ]]; then
	echo "ERROR: branch \"$branch\" does not read <type>/<description-in-kebab-case>"
	echo "Types: ${types//,/, }"
	exit 1
fi
