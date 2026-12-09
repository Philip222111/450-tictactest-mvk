#!/usr/bin/env bash
# Synchronize only non-secret OpenTofu outputs into the selected GitHub Environment.
set -euo pipefail

if [[ $# != 1 || ( $1 != staging && $1 != prod ) ]]; then
  echo 'Usage: scripts/sync_github_environment.sh staging|prod' >&2
  exit 2
fi

target=$1
if [[ $target == staging ]]; then
  root=infrastructure
else
  root=infrastructure/envs/prod
fi

command -v tofu >/dev/null || { echo 'OpenTofu is required' >&2; exit 2; }
command -v gh >/dev/null || { echo 'GitHub CLI is required' >&2; exit 2; }

output() { tofu -chdir="$root" output -raw "$1"; }
region=$(output aws_region)
instance_id=$(output instance_id)
bucket=$(output artifact_bucket)
app_url=$(output web_url)
frontend_url=$(output frontend_version_url)
backend_url=$(output backend_version_url)
console_url=$(output console_url)
public_ipv4=$(output public_ipv4)
public_dns=$(output public_dns)
security_group_id=$(output security_group_id)

for value in "$region" "$instance_id" "$bucket" "$app_url" "$frontend_url" "$backend_url" "$console_url" "$public_ipv4" "$public_dns" "$security_group_id"; do
  [[ -n $value ]] || { echo 'An OpenTofu output is empty; no GitHub variables were changed' >&2; exit 1; }
done
[[ $instance_id =~ ^i-[0-9a-f]+$ ]] || { echo 'Invalid instance_id output' >&2; exit 1; }
[[ $bucket =~ ^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$ ]] || { echo 'Invalid artifact bucket output' >&2; exit 1; }
[[ $app_url == http://* || $app_url == https://* ]] || { echo 'Expected an HTTP(S) app URL' >&2; exit 1; }

# Create the environment if needed. Values are non-secret infrastructure outputs.
if ! gh api "repos/{owner}/{repo}/environments/$target" >/dev/null 2>&1; then
  gh api --method PUT "repos/{owner}/{repo}/environments/$target" >/dev/null
fi
while IFS='=' read -r name value; do
  gh variable set "$name" --env "$target" --body "$value" >/dev/null
done <<EOF
AWS_REGION=$region
INSTANCE_ID=$instance_id
ARTIFACT_BUCKET=$bucket
APP_URL=$app_url
FRONTEND_VERSION_URL=$frontend_url
BACKEND_VERSION_URL=$backend_url
CONSOLE_URL=$console_url
PUBLIC_IPV4=$public_ipv4
PUBLIC_DNS=$public_dns
SECURITY_GROUP_ID=$security_group_id
EOF

echo "Synchronized non-secret OpenTofu outputs to GitHub Environment '$target'."
echo 'Secrets were not read, modified, or displayed.'
