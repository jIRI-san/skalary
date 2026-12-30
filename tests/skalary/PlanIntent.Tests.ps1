#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'direct plan intent contract' {
    BeforeAll {
        $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        $script:cipSkill = Join-Path $script:repoRoot 'plugins/create-implementation-plan/skills/cip/SKILL.md'
        $script:cepSkill = Join-Path $script:repoRoot 'plugins/create-implementation-plan/skills/cep/SKILL.md'
        $script:decisionProtocol = Join-Path $script:repoRoot 'plugins/create-implementation-plan/skills/cip/assets/decision-protocol.md'
        $script:ciSkill = Join-Path $script:repoRoot 'plugins/continue-implementation/skills/ci/SKILL.md'
        $script:newPlan = Join-Path $script:repoRoot 'scripts/skalary/New-Plan.ps1'
        $script:newEpic = Join-Path $script:repoRoot 'scripts/skalary/New-Epic.ps1'
        $script:intentSections = @(
            'Goal', 'Desired outcome', 'Success signals', 'Non-goals', 'Definition of done'
        )
        $script:executionAgreementPaths = @(
            'plugins/continue-implementation/skills/ci/SKILL.md'
            'plugins/autopilot/agents/autopilot.agent.md'
            'plugins/autopilot/skills/autopilot/SKILL.md'
            'plugins/unatended/skills/unattended/SKILL.md'
            'plugins/factory-loop/skills/factory-loop/SKILL.md'
        )
    }

    It 'test:cip-intent-gate keeps intent confirmation in the active planning skill' {
        $content = Get-Content -LiteralPath $script:cipSkill -Raw
        $content | Should -Match '(?s)Confirm intent;\s*draft directly'
        $content | Should -Match '(?s)Draft MVP-first vertical steps.*?For initial planning, confirm the current intent, requirements, risks, and decisions together\.\s*Persist\s+the existing planning-confirmed marker only after that confirmation'
    }

    It 'test:ci-reads-intent protects intent through the Git criteria baseline' {
        $content = Get-Content -LiteralPath $script:ciSkill -Raw
        $content | Should -Match 'Before any checklist, branch,\s*worktree, log, or source mutation'
        $content | Should -Match 'Test-PlanCriteriaBaseline'
        $content | Should -Match 'intent,\s*requirements, risks, or decisions'
    }

    It 'test:intentalignment-planning-question-bounds captures meaning without another review gate' {
        $protocol = Get-Content -LiteralPath $script:decisionProtocol -Raw
        $protocol | Should -Match 'two plausible interpretations materially change'
        $protocol | Should -Match 'sanitized request summary, confirmed interpretation and planner additions distinct'
        $protocol | Should -Match 'bounded choice'
        $protocol | Should -Match 'owner and the condition that resolves it or stops implementation'
        $protocol | Should -Match 'no more than three snippets of 240 characters per artifact'
        $protocol | Should -Match 'history informs but does not veto'
        $protocol | Should -Match 'single highest-leverage'
        $protocol | Should -Match 'Do not turn every useful planning input into a checklist or a menu'

        $cip = Get-Content -LiteralPath $script:cipSkill -Raw
        $cep = Get-Content -LiteralPath $script:cepSkill -Raw
        $cip | Should -Match 'Catch consequential interpretation ambiguity before drafting'
        $cip | Should -Match 'lightweight RFC'
        $cep | Should -Match 'existing `epic.md` Goal and Decomposition notes'
        $cep | Should -Match '(?s)sanitized summary of relevant inherited\s+intent with non-sensitive provenance'

        $epic = Get-Content -LiteralPath $script:newEpic -Raw
        $epic | Should -Match 'Selected operator wording: TBD'
        $epic | Should -Match '## Decomposition notes'
    }

    It 'test:intentalignment-handoff detects draft drift and preserves progress at runtime' {
        $preReview = Get-Content -LiteralPath (
            Join-Path $script:repoRoot 'plugins/create-implementation-plan/skills/cip/assets/pre-confirmation-review.md'
        ) -Raw
        $preReview | Should -Match 'sanitized request summary and confirmed interpretations'
        $preReview | Should -Match 'unsupported additions, omissions, scope shifts'
        $preReview | Should -Match '(?s)intent-alignment questions\s+distinct from technical findings'
        $preReview | Should -Match 'intentional openness are not\s+drift'
        $preReview | Should -Match '(?s)outstanding operator decisions in the normal final\s+confirmation'

        $dr = Get-Content -LiteralPath (
            Join-Path $script:repoRoot 'plugins/design-review/skills/dr/SKILL.md'
        ) -Raw
        $dr | Should -Match 'selected operator wording and confirmed\s+interpretations'
        $dr | Should -Match 'separately from technical findings'
        $dr | Should -Match 'not drift'

        foreach ($path in @(
                (Join-Path $script:repoRoot 'plugins/continue-implementation/skills/ci/SKILL.md')
                (Join-Path $script:repoRoot 'plugins/autopilot/agents/autopilot.agent.md')
                (Join-Path $script:repoRoot 'plugins/autopilot/skills/autopilot/SKILL.md')
            )) {
            $content = Get-Content -LiteralPath $path -Raw
            $content | Should -Match 'material intent'
            $content | Should -Match 'preserve (?:checklist and worktree )?progress'
            $content | Should -Match '42'
            $content | Should -Match 'affected criterion'
            $content | Should -Match 'reconfirmation|confirmation baseline'
            $content | Should -Match 'Test-PlanCriteriaBaseline|baseline passes'
            $content | Should -Match 'redraft unrelated'
        }
    }

    It 'presents operator questions as Markdown briefs outside input-tool fields' {
        foreach ($path in @(
                $script:decisionProtocol,
                (Join-Path $script:repoRoot '.github/copilot-instructions.md')
            )) {
            $content = Get-Content -LiteralPath $path -Raw
            $content | Should -Match 'every operator question as rendered Markdown in the conversation'
            $content | Should -Match 'question in its own paragraph'
            $content | Should -Match 'bold\s+option labels|options with bold labels'
            $content | Should -Match 'blank lines'
            $content | Should -Match 'before invoking\s+the input tool'
            $content | Should -Match 'only the short question and option labels'
            $content | Should -Match 'vscode_askQuestions'
            $content | Should -Match 'ask_user'
            $content | Should -Match 'Without a picker'
        }

        $protocol = Get-Content -LiteralPath $script:decisionProtocol -Raw
        $protocol | Should -Match '(?m)^### Retry behavior\r?$'
        $protocol | Should -Match '(?m)^1\. \*\*Retry twice \(Recommended\)\*\*\r?$'
        $protocol | Should -Match '(?m)^2\. \*\*Keep one attempt\*\*\r?$'
        $protocol | Should -Match 'Do not rely on Markdown\s+rendering inside tool fields'
        $protocol | Should -Match 'yes/no choice is trivial'

        $cip = Get-Content -LiteralPath $script:cipSkill -Raw
        $cip | Should -Match 'for every operator question, including review selections and final confirmation'
        $preReview = Get-Content -LiteralPath (
            Join-Path $script:repoRoot 'plugins/create-implementation-plan/skills/cip/assets/pre-confirmation-review.md'
        ) -Raw
        $preReview | Should -Match 'operator choice for a material\s+change'
    }

    It 'test:DecisionDetails.NonApproving keeps successive explanations at the original pending gate' {
        $protocol = Get-Content -LiteralPath $script:decisionProtocol -Raw
        $protocol | Should -Match 'explanation, not a decision or consent'
        $protocol | Should -Match 'practical and technical\s+tradeoff, alignment with or deviation from captured intent'
        $protocol | Should -Match 'what each answer would and would not\s+authorize'
        $protocol | Should -Match 'same substantive labels in their original order with the same default'
        $protocol | Should -Match 'Repeat this loop for successive details requests'
        $protocol | Should -Match 'recommendation, a timeout, dismissal, absence, or an ambiguous reply'
        $protocol | Should -Match 'details mixed with a substantive selection'
        $protocol | Should -Match 'Keep the affected decision pending or respect cancellation'
        $protocol | Should -Match 'unambiguous substantive selection returns to the original gate and its existing handler'
        $protocol | Should -Match 'does not bypass confirmation or permission checks'
        $protocol | Should -Match 'reopen only the affected criteria through the existing reconfirmation flow'
        $protocol | Should -Match 'not to routine reversible choices already delegated within\s+confirmed criteria'
        $protocol | Should -Match 'human-only gate still blocks the affected action and its dependents'
        $protocol | Should -Match 'independent,\s+already-admitted work may continue'

        $exchange = [regex]::Match($protocol,
            '(?s)## Worked exchange: pending planning choice\r?\n(?<exchange>.*?)## Language confirmation'
        ).Groups['exchange'].Value
        $exchange | Should -Match 'non-mutating illustration, not a live host interaction or a real confirmation'
        $turns = @([regex]::Matches($exchange,
                '(?s)### (?:Initial brief|First details request|Second details request)\r?\n(?<turn>.*?)(?=### |\z)'))
        $turns.Count | Should -Be 3
        foreach ($turn in $turns) {
            $text = $turn.Groups['turn'].Value
            $labels = @([regex]::Matches($text, '(?m)^\d\. \*\*(?<label>.+)\*\*\r?$') |
                    ForEach-Object { $_.Groups['label'].Value })
            $labels | Should -Be @('Keep one attempt', 'Retry twice', 'I need more details')
            $text | Should -Match '(?m)^\*\*Default:\*\* Keep one attempt\.\r?$'
        }
        foreach ($turn in $turns[1..2]) {
            $text = $turn.Groups['turn'].Value
            $text | Should -Match '\*\*Operator:\*\* I need more details'
            $text | Should -Match '\*\*Gate:\*\* Pending\. No decision, approval, criteria change, checklist advance, or dependent work'
            $text | Should -Match 'Neither answer approves implementation or deployment'
        }
        $exchange | Should -Match 'up to three attempts'
        $exchange | Should -Match 'draft states no acceptable delay, so do not\s+invent one'
        $exchange | Should -Match 'A later unambiguous `Retry twice` returns to the original planning gate'
        $exchange | Should -Match '(?s)mixed reply.*is ambiguous and leaves the decision pending'
    }

    It 'test:new-plan-scaffolds-intent writes all confirmed intent sections' {
        $ast = [System.Management.Automation.Language.Parser]::ParseFile(
            $script:newPlan,
            [ref]$null,
            [ref]$null
        )
        $function = $ast.Find({
                param($node)
                $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
                $node.Name -eq 'Get-PlanAssetScaffold'
            }, $true)
        $function | Should -Not -BeNullOrEmpty
        $scaffold = & ([scriptblock]::Create(
                $function.Extent.Text + "`nGet-PlanAssetScaffold"
            ))
        $headings = @(
            [regex]::Matches(
                (($scaffold['intent.md'] -replace "`r`n", "`n")),
                '(?m)^##\s+(.+?)\s*$'
            ) | ForEach-Object { $_.Groups[1].Value }
        )
        $headings | Should -Be $script:intentSections
        $scaffold['intent.md'] | Should -Match 'Operator request summary and confirmed interpretation'
        $scaffold['intent.md'] | Should -Match '(?m)^- Request summary: TBD'
        $scaffold['intent.md'] | Should -Not -Match 'Operator wording:'
        $scaffold['intent.md'] | Should -Match 'Omit chat excerpts and sensitive details'
        $scaffold['intent.md'] | Should -Match 'Deferred choice, owner, and resolve-or-stop condition'
        $scaffold['design.md'] | Should -Match 'Lightweight RFC'
    }

    It 'test:agreement-tolerance separates confirmed simpler outcomes from planner-added strictness' {
        $protocol = Get-Content -LiteralPath $script:decisionProtocol -Raw
        $cip = Get-Content -LiteralPath $script:cipSkill -Raw
        $protocol | Should -Match 'Before developing a stricter design'
        $protocol | Should -Match 'tolerance is materially ambiguous, ask one focused question'
        $protocol | Should -Match 'Reuse confirmed tolerance without\s+another prompt'
        $protocol | Should -Match 'neither a universal delay threshold nor a mandatory status feature'
        $protocol | Should -Match 'request summary, confirmed interpretation and consequential planner-added precision separate'
        $cip | Should -Match 'Capture the needed outcome, optional quality improvements and acceptable simpler alternatives before'

        $replay = [regex]::Match($protocol,
            '(?s)### Disposable planning agreement replay\r?\n(?<body>.*?)## Planning follow-ups'
        ).Groups['body'].Value
        $replay | Should -Match 'Synthetic local illustration, not a live host interaction'
        $replay | Should -Match 'Operator revision:\*\* "Delayed status on refresh is enough; realtime would be nice to have."'
        $replay | Should -Match 'Show operation status on refresh; delayed status is acceptable'
        $replay | Should -Match 'Realtime status is an optional improvement, not the minimum outcome'
        $replay | Should -Match 'do\s+not invent a freshness threshold'
    }

    It 'test:agreement-final-review presents every requirement and retains pending state through details and revision' {
        $protocol = Get-Content -LiteralPath $script:decisionProtocol -Raw
        $cip = Get-Content -LiteralPath $script:cipSkill -Raw
        $template = Get-Content -LiteralPath (
            Join-Path $script:repoRoot 'plugins/create-implementation-plan/skills/cip/assets/plan-template.md'
        ) -Raw
        $protocol | Should -Match 'review every REQ ID, not only changed or high-priority items'
        $protocol | Should -Match 'operator assigns Must, Should or Could'
        $protocol | Should -Match 'do not infer a priority from emphasis, wording, a recommendation or an unanswered default'
        $protocol | Should -Match 'planner-added requirement is a proposal for selection, not operator intent'
        $protocol | Should -Match 'Missing/ambiguous priorities, unresolved tolerance or a details-only answer leave affected confirmation\s+pending'
        $cip | Should -Match 'Present every REQ ID'
        $cip | Should -Match 'same final confirmation, not a second\s+approval lifecycle'
        $template | Should -Match 'every REQ ID, outcome, acceptable alternatives, validation and explicit'
        $protocol | Should -Match 'label every branch `Delivered: ...`, `Alternative: ...` or'
        $protocol | Should -Match 'Unlabelled acceptance retains strict evidence'
        $template | Should -Match '`Delivered: ...`, `Alternative: ...`, `Omitted: ...`, separated by `<br>`'

        $replay = [regex]::Match($protocol,
            '(?s)### Disposable planning agreement replay\r?\n(?<body>.*?)## Planning follow-ups'
        ).Groups['body'].Value
        $rows = @([regex]::Matches($replay,
            '(?m)^\| (REQ-\d+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \| (Must|Should|Could) \|\r?$'))
        $rows.Count | Should -Be 3
        @($rows | ForEach-Object { $_.Groups[1].Value }) | Should -Be @('REQ-1', 'REQ-2', 'REQ-3')
        @($rows | ForEach-Object { $_.Groups[5].Value }) | Should -Be @('Must', 'Should', 'Could')
        foreach ($row in $rows) {
            $row.Groups[3].Value | Should -Match '`test:status-[a-z]+`'
            $row.Groups[3].Value.Trim() | Should -Match '^Delivered: '
        }
        $rows[1].Groups[3].Value | Should -Match '<br>Alternative: .*<br>Omitted: '
        $rows[2].Groups[3].Value | Should -Match '<br>Omitted: '
        $rows[1].Groups[3].Value | Should -Match 'orchestrator may omit with reason and notification'
        $rows[2].Groups[3].Value | Should -Match 'implementor may omit with reason and notification'
        $replay | Should -Match 'operator explicitly assigned'
        $replay | Should -Match 'Operator answer:\*\* `I need more details`'
        $replay | Should -Match 'State:\*\* pending; no marker, checklist advance or dependent implementation'
        $replay | Should -Match 'Re-offer\s+`Confirm plan`, `Revise agreement`, `I need more details` with the same default'
        $replay | Should -Match 'Later operator answer:\*\* `Revise agreement`'
        $replay | Should -Match 'final confirmation is still pending. Show all three rows'
        $replay | Should -Match 'this replay does not\s+supply that answer'
    }

    It 'test:agreement-priority-routing keeps all three decision owners in execution guidance' {
        foreach ($relativePath in $script:executionAgreementPaths) {
            $content = (Get-Content (Join-Path $script:repoRoot $relativePath) -Raw) -replace '\s+', ' '
            $content | Should -Match 'Must.{0,30}[Oo]perator'
            $content | Should -Match 'Should.{0,65}[Oo]rchestrator'
            $content | Should -Match 'Could.{0,30}[Ii]mplementor'
            $content | Should -Match '(?:omit|omission) with reason and operator notification'
            $content | Should -Match 'escalat'
            $content | Should -Match '(?:[Uu]nclassified plans|Existing unclassified plans).{0,100}(?:infer|inferred)'
        }
        $agent = Get-Content (Join-Path $script:repoRoot 'plugins/autopilot/agents/autopilot.agent.md') -Raw
        $agent | Should -Match 'Never autonomously omit or downgrade'
        $agent | Should -Match 'return that choice to the orchestrator'
        $agent | Should -Match 'do not add a reviewer or assume its authority'
        $agent | Should -Match 'blocker, alternatives and rough\s+effort'
        $agent | Should -Match 'Notification is not an approval request'
    }

    It 'test:agreement-priority-routing preserves independent work when the operator is unavailable and avoids repeat prompts' {
        foreach ($relativePath in $script:executionAgreementPaths) {
            $content = (Get-Content (Join-Path $script:repoRoot $relativePath) -Raw) -replace '\s+', ' '
            $content | Should -Match 'Routine in-bounds work and confirmed alternatives need no repeat prompt'
            $content | Should -Match '(?:An|an) unavailable operator.{0,50}affected work and dependents.{0,20}block|An unavailable operator blocks affected work and dependents'
            $content | Should -Match 'independent admitted work may continue'
        }
        $ci = Get-Content -LiteralPath (Join-Path (Split-Path -Parent $script:ciSkill) 'assets\coordinated-routes.md') -Raw
        $ci | Should -Match 'including a confirmed simpler result for a Must'
        $ci | Should -Match 'Unattended/factory discretion does not override'
    }

    It 'test:agreement-priority-routing keeps Should with existing coordinators and workers out of owner records' {
        foreach ($relativePath in @(
                'plugins/continue-implementation/skills/ci/assets/app-coordinator.md'
                'plugins/continue-implementation/skills/ci/assets/container-coordinator.md'
            )) {
            $content = (Get-Content (Join-Path $script:repoRoot $relativePath) -Raw) -replace '\s+', ' '
            $content | Should -Match 'Confirmed agreement decisions'
            $content | Should -Match '(?:CI|container) orchestrator owns Should decisions'
            $content | Should -Match 'existing.{0,30}(?:record|capture)'
            $content | Should -Match 'operator notification'
            $content | Should -Match 'independent admitted (?:slices|work)'
            $content | Should -Match '(?:never accepts a slice|not turn them into passing evidence or accepted slices)'
        }
        $planRun = Get-Content (Join-Path $script:repoRoot 'plugins/unatended/skills/unattended/assets/plan-run.md') -Raw
        $planRun | Should -Match 'existing plan CI orchestrator owns Should decisions'
        $planRun | Should -Match 'outer coordinator relays them rather\s+than granting a slice worker omission authority'
        $factory = Get-Content (Join-Path $script:repoRoot 'plugins/factory-loop/skills/factory-loop/SKILL.md') -Raw
        $factory | Should -Match 'deterministic tick is not a new decision owner'
    }

    It 'test:agreement-boundaries keeps optional omission inside limits and protects required dependencies' {
        foreach ($relativePath in $script:executionAgreementPaths) {
            $content = (Get-Content (Join-Path $script:repoRoot $relativePath) -Raw) -replace '\s+', ' '
            $content | Should -Match '(?:Changing|changing) a limit.{0,70}existing owner'
            $content | Should -Match '(?:[Oo]mission cannot|[Oo]ptional omission cannot).{0,40}bypass a human-only gate or invalidate a Must'
            $content | Should -Match '(?:omission|omission decision).{0,100}(?:not|neither).{0,75}(?:evidence|completion)'
        }
        foreach ($relativePath in $script:executionAgreementPaths[0..1]) {
            $content = (Get-Content (Join-Path $script:repoRoot $relativePath) -Raw) -replace '\s+', ' '
            $content | Should -Match 'required dependent needs the absent behavior'
            $content | Should -Match 'confirmed alternative.{0,40}(?:keep that path blocked|preserves it)'
            $content | Should -Match 'large bespoke substitute'
            $content | Should -Match 'workers (?:report to the owner and never write|never write) its journal'
        }
    }

    It 'test:agreement-boundaries exposes sourced limits and library tradeoffs without blanket bans' {
        $protocol = Get-Content -LiteralPath $script:decisionProtocol -Raw
        $protocol | Should -Match 'New tables, existing UI/feature changes, libraries, authentication changes and\s+schema/API versions'
        $protocol | Should -Match 'not blanket bans or a permission checklist'
        $protocol | Should -Match 'applicable limits with their source and owner'
        $protocol | Should -Match 'Translate each selected bound into a clear implementor instruction'
        $protocol | Should -Match 'explain the need, value, alternatives, estimated AI usage\s+and complexity before implementation begins'
        $protocol | Should -Match 'Do not silently add the library or build a large bespoke\s+substitute'
        $protocol | Should -Match 'Actually changing a limit needs its existing owner.s authorized'
        $protocol | Should -Match 'not independent already-admitted work'
        $protocol | Should -Match 'no new dependencies'
        $protocol | Should -Match 'existing endpoint\s+and refresh UI is estimated at 100-500 AI credits'
        $protocol | Should -Match 'a bespoke push transport at\s+1,000-5,000 AI credits'
        $protocol | Should -Match 'keep the current status UI'
        $protocol | Should -Match 'No unrelated UI or database restriction is inferred'
    }
}
