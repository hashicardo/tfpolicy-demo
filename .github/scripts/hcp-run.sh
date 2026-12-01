#!/usr/bin/env bash
# Runs the infra/ configuration in an API-driven HCP Terraform workspace and
# reports Terraform policy results back to GitHub Actions.
#
#   hcp-run.sh plan    speculative plan (pull requests)
#   hcp-run.sh apply   plan + auto-apply (main); waits while a
#                      mandatory_overridable failure awaits an override
#
# Env: TF_API_TOKEN, TF_CLOUD_ORGANIZATION, TF_WORKSPACE
#      optional TF_HOSTNAME, CONFIG_DIR, OVERRIDE_TIMEOUT (seconds), REPORT_FILE
set -euo pipefail

MODE=${1:?usage: hcp-run.sh plan|apply}
: "${TF_API_TOKEN:?TF_API_TOKEN is not set}"
: "${TF_CLOUD_ORGANIZATION:?TF_CLOUD_ORGANIZATION is not set}"
: "${TF_WORKSPACE:?TF_WORKSPACE is not set}"

HOST=${TF_HOSTNAME:-app.terraform.io}
API="https://${HOST}/api/v2"
CONFIG_DIR=${CONFIG_DIR:-infra}
OVERRIDE_TIMEOUT=${OVERRIDE_TIMEOUT:-900}
REPORT_FILE=${REPORT_FILE:-${RUNNER_TEMP:-/tmp}/policy-report.md}
SUMMARY=${GITHUB_STEP_SUMMARY:-/dev/null}
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

api() {
  local method=$1 path=$2
  shift 2
  curl -sS --fail-with-body --retry 3 -X "$method" \
    -H "Authorization: Bearer ${TF_API_TOKEN}" \
    -H "Content-Type: application/vnd.api+json" \
    "$@" "${API}${path}"
}

# GitHub workflow commands need %, CR and LF escaped
escape() { sed -e 's/%/%25/g' -e 's/\r/%0D/g' | awk 'BEGIN{ORS="%0A"} {print}' | sed 's/%0A$//'; }

# --- 1. Upload the configuration -------------------------------------------
ws_id=$(api GET "/organizations/${TF_CLOUD_ORGANIZATION}/workspaces/${TF_WORKSPACE}" | jq -r .data.id)
speculative=$([[ $MODE == plan ]] && echo true || echo false)

cv=$(api POST "/workspaces/${ws_id}/configuration-versions" --data "$(jq -n --argjson s "$speculative" \
  '{data: {type: "configuration-versions", attributes: {"auto-queue-runs": false, speculative: $s}}}')")
cv_id=$(jq -r .data.id <<<"$cv")
upload_url=$(jq -r '.data.attributes["upload-url"]' <<<"$cv")

tar -czf "$WORK/config.tar.gz" -C "$CONFIG_DIR" .
curl -sS --fail-with-body -X PUT -H "Content-Type: application/octet-stream" \
  --data-binary @"$WORK/config.tar.gz" "$upload_url" >/dev/null

for _ in $(seq 1 60); do
  [[ $(api GET "/configuration-versions/${cv_id}" | jq -r .data.attributes.status) == uploaded ]] && break
  sleep 2
done

# --- 2. Create the run -----------------------------------------------------
title=$(git log -1 --pretty=%s 2>/dev/null || echo "manual run")
message="GitHub Actions ${GITHUB_SHA:0:7}: ${title}"
plan_only=$([[ $MODE == plan ]] && echo true || echo false)
auto_apply=$([[ $MODE == apply ]] && echo true || echo false)

run_id=$(api POST /runs --data "$(jq -n --arg msg "$message" --arg ws "$ws_id" --arg cv "$cv_id" \
  --argjson po "$plan_only" --argjson aa "$auto_apply" '{data: {type: "runs",
    attributes: {message: $msg, "plan-only": $po, "auto-apply": $aa},
    relationships: {
      workspace: {data: {type: "workspaces", id: $ws}},
      "configuration-version": {data: {type: "configuration-versions", id: $cv}}}}}')" | jq -r .data.id)

run_url="https://${HOST}/app/${TF_CLOUD_ORGANIZATION}/workspaces/${TF_WORKSPACE}/runs/${run_id}"
echo "HCP Terraform run: ${run_url}"

# --- 3. Policy report ------------------------------------------------------
reported=false
mandatory_failed=0

report_policies() {
  $reported && return
  # Wait for the setup- and plan-stage evaluations (the apply stage runs later)
  local evals=""
  for _ in $(seq 1 60); do
    evals=$(api GET "/runs/${run_id}/tf-policy-evaluations" |
      jq '.data |= map(select(.attributes["stage-type"] != "Apply"))')
    if jq -e '[.data[].attributes.status] | length > 0 and all(. != "pending" and . != "queued" and . != "running")' <<<"$evals" >/dev/null; then
      break
    fi
    sleep 3
  done
  reported=true

  : >"$WORK/results.json"
  for eval_id in $(jq -r '.data[].id' <<<"$evals"); do
    for url in $(api GET "/tf-policy-evaluations/${eval_id}/tf-policy-set-outcomes" | jq -r '.data[].attributes["policy-set-result-url"] // empty'); do
      curl -sS --fail-with-body "$url" >>"$WORK/results.json"
    done
  done

  if [[ ! -s $WORK/results.json ]]; then
    echo "No Terraform policy results for this run."
    return
  fi

  echo "::group::Raw Terraform policy results"
  jq . "$WORK/results.json"
  echo "::endgroup::"

  # One row per failed policy and resource
  jq -s -r '[.[] | (if type == "array" then .[] else . end)]
    | map(select(.status != "passed")) | .[]
    | . as $p | ((.diagnostics // [{}])[] | (.resources // [{}])[]) as $r
    | [(($p.file_name // "") | sub("\\.policy\\.hcl$"; "") | if . == "" then $p.policy_name else . end),
       $p.enforcement_level, $p.status, ($r.resource_name // "-"), ($r.error_message // $p.error_message // "")] | @tsv' \
    "$WORK/results.json" >"$WORK/failures.tsv"

  passed=$(jq -s '[.[] | (if type == "array" then .[] else . end) | select(.status == "passed")] | length' "$WORK/results.json")
  failed=$(wc -l <"$WORK/failures.tsv" | tr -d ' ')

  {
    echo "### Terraform policy results"
    echo
    echo "[HCP Terraform run](${run_url}): ${passed} policies passed, ${failed} failure(s)."
    if [[ $failed -gt 0 ]]; then
      echo
      echo "| | Policy | Enforcement | Resource | Reason |"
      echo "|---|---|---|---|---|"
    fi
  } >"$REPORT_FILE"

  while IFS=$'\t' read -r policy level _result resource msg; do
    case $level in
      mandatory)
        icon="❌"; mandatory_failed=$((mandatory_failed + 1))
        echo "::error title=Policy ${policy} (${level})::$(printf '%s: %s' "$resource" "$msg" | escape)" ;;
      mandatory_overridable)
        icon="⚠️"
        echo "::warning title=Policy ${policy} (${level})::$(printf '%s: %s' "$resource" "$msg" | escape)" ;;
      *)
        icon="ℹ️"
        echo "::notice title=Policy ${policy} (${level})::$(printf '%s: %s' "$resource" "$msg" | escape)" ;;
    esac
    printf '%s %-28s %-22s %s\n    %s\n' "$icon" "$policy" "$level" "$resource" "$msg"
    echo "| ${icon} | \`${policy}\` | ${level} | \`${resource}\` | ${msg//|/\\|} |" >>"$REPORT_FILE"
  done <"$WORK/failures.tsv"

  cat "$REPORT_FILE" >>"$SUMMARY"
}

# --- 4. Follow the run -----------------------------------------------------
last=""
override_since=""
while true; do
  status=$(api GET "/runs/${run_id}" | jq -r .data.attributes.status)
  [[ $status != "$last" ]] && echo "$(date -u +%H:%M:%S) run status: ${status}"
  last=$status

  case $status in
    tf_policy_override)
      report_policies
      if [[ -z $override_since ]]; then
        override_since=$(date +%s)
        echo "::warning title=Override required::A mandatory_overridable policy failed. Someone with 'Manage policy overrides' can override it here: ${run_url}"
        printf '\n**Awaiting override.** Approve or discard it in [HCP Terraform](%s).\n' "$run_url" | tee -a "$REPORT_FILE" >>"$SUMMARY"
        echo "Waiting up to ${OVERRIDE_TIMEOUT}s for an override..."
      elif (($(date +%s) - override_since > OVERRIDE_TIMEOUT)); then
        echo "::error::No override within ${OVERRIDE_TIMEOUT}s. The run is still waiting in HCP Terraform: ${run_url}"
        exit 1
      fi
      ;;
    tf_policy_checked | policy_checked | cost_estimated | apply_queued | applying | confirmed | post_plan_completed)
      report_policies
      ;;
    applied | planned_and_finished | planned_and_saved)
      report_policies
      if ((mandatory_failed > 0)); then
        echo "::error::${mandatory_failed} mandatory policy failure(s). See ${run_url}"
        exit 1
      fi
      echo "Run finished: ${status}"
      exit 0
      ;;
    errored | discarded | canceled | force_canceled)
      [[ $status == errored ]] && report_policies
      echo "::error::Run ${status}. See ${run_url}"
      exit 1
      ;;
  esac
  sleep 5
done
