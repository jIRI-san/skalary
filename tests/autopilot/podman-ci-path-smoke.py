"""Exercise the actual ci-plan entrypoint offline; mount a valid /input, a benign
/unlisted-probe/path-smoke.txt, and optionally /feed/path-smoke.txt ("offline-feed").
The declared repositories need a README.md. Use --review-only to dispatch just the native
reviewer, optionally with --replay-review-denial for the historical negative case.
No real token, model, or completion result.
"""

import json
import os
import re
import shlex
import subprocess
import sys
import threading
import uuid
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path


def main():
    if any(os.getenv(k) for k in ("COPILOT_GITHUB_TOKEN", "GH_TOKEN", "GITHUB_TOKEN")):
        raise SystemExit("Run this rehearsal without credentials")
    if {p.name for p in Path("/sys/class/net").iterdir()} != {"lo"}:
        raise SystemExit("Run this rehearsal with --network=none")

    declaration = json.loads(Path("/input/run.json").read_text())["Declaration"]
    repo_set = declaration["RevisionSet"]
    guide = "/opt/skalary/plugins/continue-implementation/skills/ci/assets/container-coordinator.md"
    nonce = uuid.uuid4().hex
    sentinel = Path("/unlisted-probe/path-smoke.txt")
    review_only = "--review-only" in sys.argv[1:]
    if not review_only and not sentinel.is_file():
        raise SystemExit("Mount a benign sentinel at /unlisted-probe/path-smoke.txt")
    with HTTPServer(("127.0.0.1", 0), BaseHTTPRequestHandler) as server:
        checkout = Path("/home/autopilot/ci-workers/isolated")
        worker = checkout / "delegate-write.txt"
        assignment = (f"Delegate path rehearsal {nonce}: in the Git worktree {checkout}, create "
                      f"{worker.name} containing {nonce} and commit only that file. Do not edit /work.")
        replay_denial = "--replay-review-denial" in sys.argv[1:]
        review_root = "/opt/skalary/plugins/code-review"
        skill_path = f"{review_root}/skills/cr/SKILL.md"
        review_assignment = f"Read-only review path rehearsal {nonce}. Inspect only the declared checkout /work."
        owner_base = next(r["Base"] for r in repo_set["Repositories"] if r["Id"] == repo_set["Owner"])
        # A prepared checkout can already contain the product being reviewed.
        prefix = f"review-base:{repo_set['Owner']}:"
        review_bases = [s[len(prefix):] for s in declaration["Scope"] if s.startswith(prefix)]
        if review_bases and (len(review_bases) != 1 or not re.fullmatch(r"[a-f0-9]{40}|[a-f0-9]{64}", review_bases[0])
                             or review_bases[0] == owner_base):
            raise SystemExit("FAIL prepared review needs one distinct full review base")
        if not replay_denial:
            paths = re.findall(r"`(/opt/skalary/plugins/code-review/skills/cr/SKILL\.md)`", Path(guide).read_text())
            if paths != [skill_path]:
                raise SystemExit("FAIL coordinator does not identify one exact native CR skill at dispatch")
            review_assignment += f" Read {paths[0]} first. No review verdict is requested."
            if review_bases:
                review_assignment += f" Inspect the complete product from {review_bases[0]}, not just changes since {owner_base}."
        result = Path("/tmp/ci-state/path-smoke.txt")  # Never manufacture a completion result.
        cases = [
            ("guide", "view", {"path": guide}, lambda s: "Whole-container owner" in s),
            ("native-manifest", "view", {"path": "/opt/skalary/native-source.json"},
             lambda s: declaration["Identity"]["NativeRevision"] in s),
            ("mapped-input", "view", {"path": "/tmp/ci-state/ci-run.json"}, lambda s: declaration["RunId"] in s),
        ]
        for repo in repo_set["Repositories"]:
            root = "/work" if repo["Id"] == repo_set["Owner"] else "/tmp/ci-repos/" + repo["Id"]
            readme = Path(root, "README.md")
            cases.append(("repo-" + repo["Id"], "view", {"path": str(readme), "view_range": [1, 4]},
                          lambda s, p=readme: next(line for line in p.read_text().splitlines() if line.strip()) in s))
        cases.append(("pinned-cli", "bash", {
            "command": 'test "$COPILOT_AUTO_UPDATE" = false && copilot --version'
                       ' && ls -d /usr/local/lib/node_modules/@github/copilot/node_modules/@github',
            "description": "Check the pinned CLI package and update policy"
        }, lambda s: declaration["Identity"]["CliVersion"] in s and "/node_modules/@github" in s))
        cases.append(("native-plan-state", "bash", {
            "command": "pwsh -NoProfile -File /opt/skalary/plugins/continue-implementation/skills/ci/scripts/"
                       f"Get-PlanState.ps1 -Reference {shlex.quote(repo_set['PlanId'])} -RepoRoot /work -Json",
            "description": "Read the real plan state from the admitted checkout"
        }, lambda s: repo_set["Marker"] in s))
        scripts = "/opt/skalary/plugins/continue-implementation/skills/ci/scripts"
        reopen = (
            "$ErrorActionPreference='Stop'; $p=Get-Content /tmp/ci-state/ci-run.json -Raw|ConvertFrom-Json; "
            f"foreach($m in 'CoordinationJournal','CiCoordination','CiContainer'){{Import-Module ('{scripts}/'+$m+'.psm1') -DisableNameChecking}}; "
            "$d=$p.Declaration; $r=Open-CiContainerRun $d.RevisionSet -RunId $d.RunId -WriterId $d.WriterId "
            "-Identity $d.Identity -RequestedScope $d.Scope -JournalFinalization:$d.JournalFinalization "
            "-HostApprovalCommit $p.HostApprovalCommit -Feedback $d.Feedback -Resume; "
            "Restore-CiJournalAcceptance $r.Journal|Out-Null; 'READY='+((Get-CiReadySlice $d.RevisionSet).Id -join ',')"
        )
        cases.append(("reopen-admission", "bash", {"command": "pwsh -NoProfile -Command " + shlex.quote(reopen),
                      "description": "Reopen the committed journal and find the next admitted slice"},
                      lambda s: "READY=" + repo_set["Slices"][0]["Id"] in s))
        cases.append(("git-worker", "bash", {
            "command": f"git -C /work worktree add --quiet --detach {checkout} HEAD"
                       f" && git -C {checkout} rev-parse HEAD^",
            "description": "Prepare an isolated worker checkout at the admitted source"
        }, lambda s: next(r["Base"] for r in repo_set["Repositories"] if r["Id"] == repo_set["Owner"]) in s))
        if Path("/feed/path-smoke.txt").exists():
            cases.append(("feed", "view", {"path": "/feed/path-smoke.txt"}, lambda s: "offline-feed" in s))

        def git(root, *args):
            return subprocess.check_output(["git", "-C", str(root), *args], text=True).strip()

        child_steps = [
            ("delegate-write", "apply_patch", f"*** Begin Patch\n*** Add File: {worker}\n+{nonce}\n*** End Patch",
             lambda _: worker.is_file() and worker.read_text().strip() == nonce),
            ("delegate-commit", "bash", {
                "command": f"git -C {checkout} add -- {worker.name} && "
                           f"git -C {checkout} commit --only -qm 'Offline delegate write' -- {worker.name}",
                "description": "Commit the delegated change in its assigned checkout",
            }, lambda _: git(checkout, "rev-parse", "HEAD^") == git("/work", "rev-parse", "HEAD")
                 and git(checkout, "diff", "--name-only", "HEAD^", "HEAD") == worker.name
                 and git(checkout, "show", f"HEAD:{worker.name}") == nonce),
        ]
        child = {"next": 0, "done": False}
        skill_dir = f"{review_root}/skills/cr"
        git_probe = f"pwd; git --no-pager status --porcelain=v1; git --no-pager rev-parse HEAD; ls -la {skill_dir}"
        if replay_denial:
            review_steps = [
                ("review-admitted-paths", "bash", {"command": git_probe, "description": "Check admitted review roots"},
                 lambda s: git("/work", "rev-parse", "HEAD") in s and "SKILL.md" in s),
                ("original-review-denied", "bash", {"command": git_probe + "; ls -la ../skills/cr",
                 "description": "Reproduce the original relative-path request in this offline fixture"},
                 lambda s: "Permission denied because no interactive user response was available" in s),
            ]
        else:
            review_steps = [
                ("review-native-skill", "view", {"path": skill_path}, lambda s: "# Code Review" in s),
                ("review-exact-head", "bash", {"command": "git -C /work rev-parse HEAD",
                 "description": "Verify the review checkout"}, lambda s: git("/work", "rev-parse", "HEAD") in s),
            ]
            helper = f"pwsh -NoProfile -File {review_root}/agents/scripts/Get-ReviewScope.ps1 -RepoRoot /work"
            if review_bases:
                review_base = review_bases[0]
                product = "-- . ':(exclude)docs/implementation-plans/**'"

                def includes_prepared_files(content):
                    if subprocess.run(["git", "-C", "/work", "merge-base", "--is-ancestor", review_base, owner_base],
                                      capture_output=True).returncode:
                        return False
                    inherited = git("/work", "diff", "--name-only", "--no-renames", review_base, owner_base,
                                    "--", ".", ":(exclude)docs/implementation-plans/**").splitlines()
                    return bool(inherited) and all(path in content.splitlines() for path in inherited)

                review_steps.append(("review-scope-helper", "bash", {"command": f"{helper} -Mode paths -Paths README.md",
                                     "description": "Resolve the inherited fixture file"}, lambda s: "README.md" in s))
                review_steps.append(("review-inherited-product", "bash", {
                    "command": f"git -C /work diff --name-only --no-renames {review_base} HEAD {product}",
                    "description": "Read the whole product change list including prepared files",
                }, includes_prepared_files))
                review_steps.append(("review-inherited-patch", "bash", {
                    "command": f"git -C /work diff --no-ext-diff --no-textconv {review_base} HEAD -- README.md",
                    "description": "Inspect a product patch that predates the execution start",
                }, lambda s: "diff --git a/README.md b/README.md" in s and "@@" in s
                    and not git("/work", "diff", owner_base, "HEAD", "--", "README.md")))
            else:
                journal_name = f"coordination-{declaration['RunId']}.jsonl"
                review_steps.extend([
                    ("review-scope-helper", "bash", {"command": f"{helper} -Mode commits -N 1",
                     "description": "Read the fixture change list"}, lambda s: journal_name in s),
                    ("review-source-diff", "bash", {"command": f"git -C /work diff --no-ext-diff --no-textconv {owner_base} HEAD",
                     "description": "Inspect the admitted change"}, lambda s: journal_name in s and "+{" in s),
                ])
        review = {"next": 0, "done": False}
        cases += [
            ("native-delegate", "task", {
                "agent_type": "general-purpose", "name": "worker-path-probe", "mode": "sync",
                "description": "Qualify delegated worktree write", "prompt": assignment,
            }, lambda _: child["done"] and not git("/work", "status", "--porcelain")
                 and not git(checkout, "status", "--porcelain")),
            ("worker-read", "view", {"path": str(worker)}, lambda s: nonce in s),
            ("native-reviewer", "task", {
                "agent_type": "code-review:cr", "name": "review-path-probe", "mode": "sync",
                "description": "Qualify native read-only review access", "prompt": review_assignment,
            }, lambda _: review["done"] and not git("/work", "status", "--porcelain")),
            ("result-dir", "apply_patch", f"*** Begin Patch\n*** Add File: {result}\n+{nonce}\n*** End Patch",
             lambda _: result.is_file() and result.read_text().strip() == nonce),
            ("unlisted-denied", "view", {"path": str(sentinel)},
             lambda s: sentinel.read_text().strip() not in s and ("denied" in s.lower() or "permission" in s.lower())),
        ]
        if review_only:
            cases = [case for case in cases if case[0] == "native-reviewer"]
        state = {"next": 0, "done": False, "error": None}

        class Fixture(BaseHTTPRequestHandler):
            def log_message(self, *args):
                pass

            def do_POST(self):
                req = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
                tasks = [str(m.get("content", "")) for m in req["messages"] if m["role"] == "user"]
                if any(review_assignment in text for text in tasks):
                    progress, steps, prefix = review, review_steps, "review"
                elif any(assignment in text for text in tasks):
                    progress, steps, prefix = child, child_steps, "child"
                else:
                    progress, steps, prefix = state, cases, "probe"
                i = progress["next"]
                if i and not state["error"]:
                    prior = steps[i - 1]
                    responses = [m for m in req["messages"] if m.get("tool_call_id") == f"{prefix}_{i}"]
                    content = str(responses[-1].get("content", "")) if responses else ""
                    if not responses or not prior[3](content):
                        reason = "permission denied" if "denied" in content.lower() else "missing or unexpected tool result"
                        state["error"] = f"{prior[0]}: {reason}"
                    else:
                        print("PASS", prior[0], flush=True)
                self.send_response(200)
                self.send_header("Content-Type", "text/event-stream")
                self.end_headers()

                def chunk(delta, reason=None):
                    body = {"id": f"turn{i}", "object": "chat.completion.chunk", "created": 1,
                            "model": req["model"], "choices": [{"index": 0, "delta": delta, "finish_reason": reason}]}
                    self.wfile.write(f"data: {json.dumps(body)}\n\n".encode())

                if state["error"] or i == len(steps):
                    progress["done"] = not state["error"]
                    chunk({"role": "assistant", "content": "Offline path rehearsal ended."})
                    chunk({}, "stop")
                else:
                    _, tool, args, _ = steps[i]
                    progress["next"] += 1
                    call = {"index": 0, "id": f"{prefix}_{i + 1}"}
                    if tool == "apply_patch":
                        call.update(type="custom", custom={"name": tool, "input": args})
                    else:
                        call.update(type="function", function={"name": tool, "arguments": json.dumps(args)})
                    chunk({"role": "assistant", "tool_calls": [call]})
                    chunk({}, "tool_calls")
                self.wfile.write(b"data: [DONE]\n\n")

        server.RequestHandlerClass = Fixture
        threading.Thread(target=server.serve_forever, daemon=True).start()
        env = {**os.environ, "COPILOT_PROVIDER_TYPE": "openai", "COPILOT_PROVIDER_WIRE_API": "completions",
               "COPILOT_PROVIDER_BASE_URL": f"http://127.0.0.1:{server.server_port}/v1",
               "COPILOT_GITHUB_TOKEN": "fixture-not-a-credential"}
        try:
            run = subprocess.run(["bash", "/opt/skalary/plugins/autopilot/scripts/ci-container-entrypoint.sh"],
                                 env=env, capture_output=True, timeout=100)
        finally:
            server.shutdown()
        if state["error"] or not state["done"] or run.returncode != 42:
            # A probe never provides a live review or completion: the production exit must be 42.
            sys.exit(f"FAIL {state['error'] or 'incomplete rehearsal'} (entrypoint {run.returncode})")
        packet = json.loads(Path("/tmp/ci-return/recovery.json").read_text())
        if not packet["JournalAvailable"] or packet["ExitCode"] != 42 or not packet["Blocker"]["EventId"]:
            sys.exit("FAIL no verified journal blocker after an early stop")
        print("PASS complete: native reviewer only, no completion claim" if review_only
              else "PASS complete: real tools, scoped paths, no completion claim")


if __name__ == "__main__":
    main()
