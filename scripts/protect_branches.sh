#!/usr/bin/env sh
# Bật bảo vệ nhánh main/develop và tự xóa nhánh sau merge. Cần gh đăng nhập bằng tài khoản admin repo.
set -eu

repo=${EVSG_REPO:-monster9k/ev-sharegrid}

for branch in main develop; do
  gh api -X PUT "repos/$repo/branches/$branch/protection" --input - <<JSON
{
  "required_status_checks": {
    "strict": true,
    "contexts": ["Quy ước Git", "Format, analyze, test", "Python test (backend + AI, PostGIS)"]
  },
  "enforce_admins": true,
  "required_pull_request_reviews": {
    "required_approving_review_count": 0,
    "dismiss_stale_reviews": true
  },
  "restrictions": null,
  "required_linear_history": false,
  "allow_force_pushes": false,
  "allow_deletions": false,
  "required_conversation_resolution": true
}
JSON
  echo "Đã bảo vệ $branch"
done

gh api -X PATCH "repos/$repo" -F delete_branch_on_merge=true >/dev/null
echo "Đã bật tự xóa nhánh sau merge"

for branch in main develop; do
  gh api "repos/$repo/branches/$branch/protection" \
    --jq "\"$branch: checks=\" + (.required_status_checks.contexts|join(\", \")) + \" | admins=\" + (.enforce_admins.enabled|tostring)"
done
gh api "repos/$repo" --jq '"delete_branch_on_merge=" + (.delete_branch_on_merge|tostring)'
