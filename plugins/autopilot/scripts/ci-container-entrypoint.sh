#!/bin/bash
set -euo pipefail

ci_container_exit_code() {
    local cli_code="$1" has_result="$2" rebundle="$3" halt="$4"
    if [ "${cli_code}" -ne 0 ]; then printf '%s\n' "${cli_code}"
    elif [ "${rebundle}" = true ]; then printf '43\n'
    elif [ "${halt}" = true ] || [ "${has_result}" != true ]; then printf '42\n'
    else printf '0\n'; fi
}

ci_container_prepare_control_directory() {
    mkdir -p -- "$1"
}

ci_container_model_args() {
    local selection
    selection="$(pwsh -NoProfile -Command '
        $ErrorActionPreference = "Stop"
        $binding = (Import-PowerShellDataFile /opt/skalary/plugins/autopilot/skills/autopilot/assets/model-aliases.psd1).Aliases["primary-model-high"]
        if ($binding.Cli -cne "gpt-6.1-sol") { throw "Whole-container requires its admitted direct binding." }
        if ($binding.ContainsKey("DesiredFusionTier")) {
            if ($binding.DesiredFusionTier -cne "high") { throw "Whole-container requires Fusion High." }
            "fusion"
        } else { "gpt-6.1-sol" }
    ')" || {
        echo "ERROR: Whole-container model policy request failed." >&2; return 42;
    }
    case "$selection" in
        fusion) printf '%s\n' --model fusion --fusion-tier high ;;
        gpt-6.1-sol)
            echo "WARNING: Admitted policy has no Fusion tier; retaining direct Sol. Desired Fusion is not applied." >&2
            printf '%s\n' --model gpt-6.1-sol ;;
        *) echo "ERROR: Invalid whole-container model selection." >&2; return 42 ;;
    esac
    printf '%s\n' --context default --effort high
}

ci_container_cli_args() {
    local input=/input/run.json state=/tmp/ci-state name repo feed names repos
    names="$(jq -er '.Declaration.Identity.NativeCompanions | select(length > 0) | .[]' "$input")" || return 42
    while IFS= read -r name; do
        [[ "$name" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ && -f "/opt/skalary/plugins/$name/plugin.json" ]] || return 42
        printf '%s\n' --plugin-dir "/opt/skalary/plugins/$name"
    done <<< "$names"
    local cli
    cli="$(readlink -f "$(command -v copilot)")" || return 42
    [[ "$cli" == /usr/local/lib/node_modules/@github/copilot/npm-loader.js ]] || return 42
    printf '%s\n' --add-dir /opt/skalary --add-dir "${cli%/*}" --add-dir "$state" --add-dir /home/autopilot/ci-workers
    repos="$(jq -r '.Declaration.RevisionSet | .Owner as $owner | .Repositories[] | select(.Id != $owner) | .Id' "$input")" || return 42
    while IFS= read -r repo; do
        [[ -n "$repo" ]] || continue
        [[ "$repo" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ && -d "/tmp/ci-repos/$repo" ]] || return 42
        printf '%s\n' --add-dir "/tmp/ci-repos/$repo"
    done <<< "$repos"
    if [[ -d /feed ]]; then printf '%s\n' --add-dir /feed; fi
    feed="$(jq -r '.OperatorResponse.FeedDirectory // empty' "$state/ci-run.json")" || return 42
    if [[ -n "$feed" ]]; then
        [[ "$feed" =~ ^/tmp/ci-resume-feed-[0-9a-f]{64}$ && -d "$feed" && ! -L "$feed" ]] || return 42
        printf '%s\n' --add-dir "$feed"
    fi
}

if [[ "${BASH_SOURCE[0]}" != "$0" ]]; then return 0; fi

[ -f /input/run.json ] && [ -n "${COPILOT_GITHUB_TOKEN:-}" ] || {
    echo "ERROR: Whole-container admission or Copilot credential is missing." >&2; exit 42;
}
for name in GH_TOKEN GITHUB_TOKEN ADO_TOKEN AZURE_CLIENT_SECRET AWS_ACCESS_KEY_ID SSH_AUTH_SOCK; do
    [ -z "${!name:-}" ] || { echo "ERROR: Forbidden credential capability: ${name}" >&2; exit 42; }
done
for socket in /var/run/docker.sock /run/podman/podman.sock /run/user/*/podman/podman.sock; do
    [ ! -S "$socket" ] || { echo "ERROR: Host container-engine socket is forbidden." >&2; exit 42; }
done
for name in CONTAINER_HOST CONTAINER_CONNECTION DOCKER_HOST; do
    [ -z "${!name:-}" ] || { echo "ERROR: Host container-engine connection is forbidden: ${name}" >&2; exit 42; }
done
export GH_CONFIG_DIR=/tmp/ci-no-git-auth
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_TERMINAL_PROMPT=0
export COPILOT_AUTO_UPDATE=false
unset COPILOT_ALLOW_ALL
mkdir -p /tmp/ci-return /tmp/autopilot-usage /tmp/autopilot-transcripts /home/autopilot/ci-workers /tmp/ci-state
ci_container_prepare_control_directory /tmp/ci-control
[ ! -f /tmp/ci-state/ci-result.json ] || {
    echo "ERROR: Lost live terminal result; do not replay completed review or finalization." >&2; exit 42;
}
pid=""
preserve() {
    local code="$1"
    trap - TERM INT
    if [ -n "${pid}" ]; then kill -TERM "${pid}" 2>/dev/null || true; wait "${pid}" || true; fi
    # Native export includes only admitted/run-owned refs and bounded metadata. Dirty files stay retained.
    pwsh -NoProfile -File /opt/skalary/plugins/autopilot/scripts/prepare-ci-container.ps1 \
        -StopCode "${code}" -Export || {
        echo "ERROR: Recovery export failed for original container exit ${code}; retain its filesystem." >&2
        exit 70
    }
    exit "${code}"
}
trap 'preserve 143' TERM INT
# Initialization maps transport paths and relays only a validated explicit operator response.
pwsh -NoProfile -File /opt/skalary/plugins/autopilot/scripts/prepare-ci-container.ps1 || preserve 42
cd /work
args_output="$(ci_container_cli_args)" || preserve 42
mapfile -t native_args <<< "$args_output"
model_output="$(ci_container_model_args)" || preserve 42
mapfile -t model_args <<< "$model_output"
session="$(jq -er .AttemptId /input/run.json)"
resume=()
if [ -f /tmp/ci-session-started ]; then resume=(--resume "${session}"); else resume=(--session-id "${session}"); fi
touch /tmp/ci-session-started
prompt="Whole-container CI parent. Read /opt/skalary/plugins/continue-implementation/skills/ci/assets/container-coordinator.md first. Native startup already verified the CLI/image, mapped the run in /tmp/ci-state/ci-run.json, and committed the admitted journal. Reopen that journal as documented; do not inventory credentials, runtime caches or transport/control directories. Own only the declared plan, check ready slices, integrate serially and run the sole final /cr inside this container. No app coordination, recursive /ci, host execution, publication/deployment or human approval. On a denied action or missing authority preserve work and stop 42; offline missing packages stop 43. Write /tmp/ci-state/ci-result.json only through Complete-CiContainerRun with the original live review binding; never reconstruct it from files."
usage_id="$(cat /proc/sys/kernel/random/uuid)"
copilot -p "${prompt}" "${native_args[@]}" "${resume[@]}" \
    "${model_args[@]}" --agent autopilot:autopilot --no-ask-user --allow-all-tools \
    --usage-output-file="/tmp/autopilot-usage/session-usage-whole-plan-${usage_id}.json" \
    --share=/tmp/autopilot-transcripts/whole-plan.md &
pid=$!
set +e
wait "${pid}"
code=$?
set -e
pid=""
has_result=false; rebundle=false; halt=false
[ ! -f /tmp/ci-state/ci-result.json ] || has_result=true
[ ! -f /work/.autopilot-rebundle-needed ] || rebundle=true
[ ! -f /work/.autopilot-halt ] || halt=true
code="$(ci_container_exit_code "${code}" "${has_result}" "${rebundle}" "${halt}")"
if [ "${code}" -eq 42 ] && [ "${has_result}" != true ]; then
    echo "ERROR: CLI exit alone is not live source-bound completion." >&2
fi
preserve "${code}"
