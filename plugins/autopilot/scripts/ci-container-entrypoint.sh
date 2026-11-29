#!/bin/bash
set -euo pipefail

ci_container_exit_code() {
    local cli_code="$1" has_result="$2" rebundle="$3" halt="$4"
    if [ "${cli_code}" -ne 0 ]; then printf '%s\n' "${cli_code}"
    elif [ "${rebundle}" = true ]; then printf '43\n'
    elif [ "${halt}" = true ] || [ "${has_result}" != true ]; then printf '42\n'
    else printf '0\n'; fi
}

if [[ "${BASH_SOURCE[0]}" != "$0" ]]; then return 0; fi

[ -f /input/run.json ] && [ -n "${COPILOT_GITHUB_TOKEN:-}" ] || {
    echo "ERROR: Whole-container admission or Copilot credential is missing." >&2; exit 42;
}
for name in GH_TOKEN GITHUB_TOKEN ADO_TOKEN AZURE_CLIENT_SECRET AWS_ACCESS_KEY_ID SSH_AUTH_SOCK; do
    [ -z "${!name:-}" ] || { echo "ERROR: Forbidden credential capability: ${name}" >&2; exit 42; }
done
[ ! -S /var/run/docker.sock ] || { echo "ERROR: Nested Docker authority is forbidden." >&2; exit 42; }
export GH_CONFIG_DIR=/tmp/ci-no-git-auth
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_TERMINAL_PROMPT=0
unset COPILOT_ALLOW_ALL
mkdir -p /tmp/ci-return /tmp/autopilot-usage /tmp/autopilot-transcripts /tmp/ci-workers
[ ! -f /tmp/ci-result.json ] || {
    echo "ERROR: Lost live terminal result; do not replay completed review or finalization." >&2; exit 42;
}
native_args=()
while IFS= read -r plugin; do
    [ -f "/opt/skalary/plugins/${plugin}/plugin.json" ] || exit 42
    native_args+=(--plugin-dir "/opt/skalary/plugins/${plugin}")
done < <(jq -er '.Declaration.Identity.NativeCompanions[]' /input/run.json)

# Initialization maps only transport paths; criteria and portable journal declarations retain their identity.
pwsh -NoProfile -File /opt/skalary/plugins/autopilot/scripts/prepare-ci-container.ps1 || exit 42
cd /work
session="$(jq -er .AttemptId /input/run.json)"
resume=()
if [ -f /tmp/ci-session-started ]; then resume=(--resume "${session}"); else resume=(--session-id "${session}"); fi
touch /tmp/ci-session-started
pid=""
preserve() {
    local code="$1"
    trap - TERM INT
    if [ -n "${pid}" ]; then kill -TERM "${pid}" 2>/dev/null || true; wait "${pid}" || true; fi
    if [ "${code}" -ne 0 ]; then
        pwsh -NoProfile -File /opt/skalary/plugins/autopilot/scripts/prepare-ci-container.ps1 \
            -StopCode "${code}" || exit 70
    fi
    # Bundles preserve committed work. Dirty files remain in this retained container, never auto-staged.
    while IFS= read -r repo; do
        root="/tmp/ci-repos/${repo}"
        [ "${repo}" = "$(jq -r .Declaration.RevisionSet.Owner /input/run.json)" ] && root=/work
        git -C "${root}" bundle create "/tmp/ci-return/${repo}.bundle" --all || {
            echo "ERROR: Recovery bundle failed; retain container filesystem." >&2; exit 70;
        }
    done < <(jq -er '.Declaration.RevisionSet.Repositories[].Id' /input/run.json)
    exit "${code}"
}
trap 'preserve 143' TERM INT
prompt="Whole-container CI parent. Run only the admitted plan in /tmp/ci-run.json using the installed whole-container guide. You own all ready slices, serial integration, current checks and the sole final /cr inside this container. No app coordination, recursive /ci, host execution, PR/publication/deployment or human approval. Use the existing journal, qualified identity and the same session on resume. On denied action or missing authority preserve work and stop 42; offline missing packages stop 43; other failures remain nonzero. Write /tmp/ci-result.json only through Complete-CiContainerRun with the original live review binding; never reconstruct it from files. Read /opt/skalary/plugins/continue-implementation/skills/ci/assets/container-coordinator.md first."
usage_id="$(cat /proc/sys/kernel/random/uuid)"
copilot -p "${prompt}" "${native_args[@]}" "${resume[@]}" \
    --model gpt-6.1-sol --context default --effort high --agent autopilot --no-ask-user --allow-all-tools \
    --usage-output-file="/tmp/autopilot-usage/session-usage-whole-plan-${usage_id}.json" \
    --share=/tmp/autopilot-transcripts/whole-plan.md &
pid=$!
set +e
wait "${pid}"
code=$?
set -e
pid=""
has_result=false; rebundle=false; halt=false
[ ! -f /tmp/ci-result.json ] || has_result=true
[ ! -f /work/.autopilot-rebundle-needed ] || rebundle=true
[ ! -f /work/.autopilot-halt ] || halt=true
code="$(ci_container_exit_code "${code}" "${has_result}" "${rebundle}" "${halt}")"
if [ "${code}" -eq 42 ] && [ "${has_result}" != true ]; then
    echo "ERROR: CLI exit alone is not live source-bound completion." >&2
fi
preserve "${code}"
