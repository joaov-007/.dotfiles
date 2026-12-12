#!/usr/bin/env bash
# Git linear push script
# Fetches remote changes and rebases local commits on top,
# then pushes to maintain a clean linear history
#
# Usage: git linear-push
#
# This is ideal for branches where you want to maintain a straight-line
# commit history without merge commits (e.g., master/main branches).

set -euo pipefail

BRANCH="${1:-master}"

echo "📥 Fetching origin/${BRANCH}..."
git fetch origin "${BRANCH}"

echo "🔄 Rebasing local commits onto origin/${BRANCH}..."
git rebase "origin/${BRANCH}"

echo "🚀 Pushing to origin/${BRANCH}..."
git push origin "${BRANCH}"

echo "✅ Successfully pushed with linear history!"