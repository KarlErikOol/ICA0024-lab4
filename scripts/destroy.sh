#!/usr/bin/env bash
# Destroy the whole lab: monitoring, app, network, then the shared setup.
# Terraform shows each part and asks before destroying it.
# Usage: ./scripts/destroy.sh [extra terraform destroy args, e.g. -auto-approve]
set -euo pipefail
cd "$(dirname "$0")/.."

bucket=group3-lab4-tfstate
parts="monitoring app network" # each one uses the next, so this order matters

# Where each part's code is. App and monitoring have their own repos, which
# must be cloned next to this one, on an up-to-date main.
dir_of() {
  case $1 in
    monitoring) echo ../ICA0024-lab4-monitoring ;;
    app) echo ../ICA0024-lab4-app ;;
    network) echo network ;;
  esac
}

if ! aws sts get-caller-identity >/dev/null; then
  echo "Log in first: export AWS_PROFILE=taltech && aws sso login" >&2
  exit 1
fi

# Every state file in the bucket is a part that was deployed.
states=$(aws s3api list-objects-v2 --bucket "$bucket" --region eu-north-1 \
  --query "Contents[?ends_with(Key, '.tfstate')].Key" --output text)
[ "$states" = "None" ] && states=""

# Check everything before destroying anything: deleting the bucket would lose
# track of a part this script doesn't know or have the code for.
for state in $states; do
  part=${state%/terraform.tfstate}
  case " $parts " in
    *" $part "*) ;;
    *) echo "Unknown state $state in $bucket, add it to 'parts' in $0" >&2; exit 1 ;;
  esac
  if ! ls "$(dir_of "$part")"/*.tf >/dev/null 2>&1; then
    echo "$part is deployed but its code isn't in $(dir_of "$part"). Clone it there, or run: git switch main && git pull" >&2
    exit 1
  fi
done

for part in $parts; do
  case " $(echo $states) " in
    *" $part/terraform.tfstate "*) ;;
    *) echo "== $part: never deployed, skipping"; continue ;;
  esac
  echo "== $part"
  terraform -chdir="$(dir_of "$part")" init -input=false >/dev/null
  terraform -chdir="$(dir_of "$part")" destroy "$@"
done

if [ ! -f network/bootstrap/terraform.tfstate ]; then
  echo "All parts are destroyed. The state bucket and role are left: run this" >&2
  echo "again on the computer that did the first-time setup." >&2
  exit 1
fi

# Only the bucket and the roles' permissions: the student account can't delete
# the roles themselves. Terraform warns about -target, which is expected here.
echo "== shared setup"
terraform -chdir=network/bootstrap init -input=false >/dev/null
terraform -chdir=network/bootstrap destroy \
  -target=aws_s3_bucket.state -target=aws_iam_role_policy.github \
  -target=aws_iam_role_policy.other_repos "$@"

cat <<'EOF'

Done. To check that nothing is left (terminated servers can show for an hour):
  aws resourcegroupstaggingapi get-resources --tag-filters Key=Project,Values=group3-lab4 --region eu-north-1 --query 'ResourceTagMappingList[].ResourceARN'
EOF
