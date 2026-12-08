#!/usr/bin/env bash
set -euo pipefail

types=""
scopes=""
for arg in "$@"; do
	case $arg in
	--types=*) types=${arg#--types=} ;;
	--scopes=*) scopes=${arg#--scopes=} ;;
	*)
		echo "Unknown argument: $arg" >&2
		exit 2
		;;
	esac
done
if [[ -z $types ]]; then
	echo "Missing --types=<type>:<emoji>,…" >&2
	exit 2
fi

# In a GitHub Actions pull_request run, PR_NUMBER and PR_TITLE come from the event.
if [[ -n ${PR_TITLE:-} ]]; then
	branch=$GITHUB_HEAD_REF
	title=$PR_TITLE
	number=$PR_NUMBER
	repo=$GITHUB_REPOSITORY
else
	pr=$(gh pr view --json number,title,headRefName,url 2>/dev/null) || exit 0
	branch=$(jq --raw-output '.headRefName' <<<"$pr")
	title=$(jq --raw-output '.title' <<<"$pr")
	number=$(jq --raw-output '.number' <<<"$pr")
	repo=$(jq --raw-output '.url | split("/") | .[2:5] | join("/")' <<<"$pr")
fi

kind=${branch%%/*}
emoji=""
names=()
IFS=, read -ra pairs <<<"$types"
for pair in "${pairs[@]}"; do
	names+=("${pair%%:*}")
	if [[ ${pair%%:*} == "$kind" ]]; then
		emoji=${pair#*:}
	fi
done
if [[ -z $emoji ]]; then
	echo "ERROR: branch must start with one of ${names[*]} (got '$kind')"
	exit 1
fi

rest=$(printf '%s' "$title" | sed 's/^[^[:alnum:]]*//')

# A type listed in --scopes also names a scope, so `deps: bump x` stays a valid title.
alternation=$(
	IFS='|'
	echo "${names[*]}"
)
if [[ $rest =~ ^($alternation)(\([^\)]*\))?!?: ]]; then
	if [[ -n ${BASH_REMATCH[2]} || ,$scopes, != *,${BASH_REMATCH[1]},* ]]; then
		echo "ERROR: the title repeats the type: write '<emoji> <scope>: <subject>', the branch already says '$kind'"
		exit 1
	fi
fi

if [[ $title != "$emoji $rest" ]]; then
	gh pr edit "$number" --repo "$repo" --title "$emoji $rest"
fi
