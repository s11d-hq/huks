#!/usr/bin/env bash
set -euo pipefail

base=""
types=""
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
if [[ -z $base || -z $types ]]; then
	echo "Missing --branch=<base branch> or --types=<type>:<emoji>,…" >&2
	exit 2
fi

names=()
emojis=()
IFS=, read -ra pairs <<<"$types"
for pair in "${pairs[@]}"; do
	names+=("${pair%%:*}")
	emojis+=("${pair#*:}")
done
alternation=$(
	IFS='|'
	echo "${names[*]}"
)

# In a GitHub Actions pull_request run, the pull request comes from the event.
if [[ -n ${PR_TITLE:-} ]]; then
	branch=$GITHUB_HEAD_REF
else
	branch=$(git rev-parse --abbrev-ref HEAD)
fi
# A detached HEAD (mid-rebase, bisect) carries no branch name to check.
if [[ $branch == "$base" || $branch == HEAD ]]; then
	exit 0
fi

if [[ ! $branch =~ ^($alternation)/[a-z0-9][a-z0-9-]*$ ]]; then
	echo "ERROR: branch \"$branch\" does not read <type>/<description-in-kebab-case>"
	echo "Types: ${names[*]}"
	exit 1
fi

# The pull request title only matters once the branch leaves the machine: at a push,
# where prek sets the pushed refs, or on a CI pull_request event.
if [[ -z ${PRE_COMMIT_REMOTE_BRANCH:-} && -z ${PR_TITLE:-} ]]; then
	exit 0
fi

kind=${branch%%/*}
for i in "${!names[@]}"; do
	if [[ ${names[$i]} == "$kind" ]]; then
		emoji=${emojis[$i]}
	fi
done

if [[ -n ${PR_TITLE:-} ]]; then
	title=$PR_TITLE
	number=$PR_NUMBER
	repo=$GITHUB_REPOSITORY
else
	pr=$(gh pr view --json number,url,title --jq '.number, .url, .title' 2>/dev/null) || exit 0
	{
		read -r number
		read -r url
		read -r title
	} <<<"$pr"
	repo=${url#*://*/}
	repo=${repo%/pull/*}
fi

rest=$(printf '%s' "$title" | sed 's/^[^[:alnum:]]*//')

# A bare `deps: bump x` reads as a scope; only the Conventional Commits forms name the type.
if [[ $rest =~ ^($alternation)(\([^\)]*\)!?|!): ]]; then
	echo "ERROR: the title repeats the type: write '<emoji> <scope>: <subject>', the branch already says '$kind'"
	exit 1
fi

if [[ $title != "$emoji $rest" ]]; then
	gh pr edit "$number" --repo "$repo" --title "$emoji $rest"
fi
