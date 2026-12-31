#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Native feedback command retirement' {
    It 'test:FactoryFeedback.RetiredCommands exposes only the retained CI feedback routes in the native catalog' {
        $root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        $catalog = Get-Content (Join-Path $root '.github\plugin\marketplace.json') -Raw | ConvertFrom-Json
        $catalog.plugins.name | Should -Not -Contain 'self-improvement'
        $surfaces = @(Join-Path $root '.github') + @($catalog.plugins | ForEach-Object { Join-Path $root $_.source })
        foreach ($surface in $surfaces) {
            foreach ($retired in @('si', 'pfb')) {
                foreach ($resource in @("skills\$retired\SKILL.md", "prompts\$retired.prompt.md", "commands\$retired.md")) {
                    Test-Path (Join-Path $surface $resource) | Should -BeFalse -Because "$surface must not offer $retired"
                }
            }
        }
        $ci = @($catalog.plugins | Where-Object name -CEQ 'continue-implementation')
        $ci.Count | Should -Be 1
        $skill = Join-Path (Join-Path $root $ci[0].source) 'skills\ci'
        (Get-Content (Join-Path $skill 'SKILL.md') -Raw) |
            Should -Match '(?m)^Named-consumer advice:.*\]\(\./assets/terminal-feedback\.md\)'
        $advice = Get-Content (Join-Path $skill 'assets\terminal-feedback.md') -Raw
        $advice | Should -Match 'Get-RecentRunAdvice\.ps1'
        $advice | Should -Not -Match '/(?:si|pfb)\b'
        foreach ($helper in @('Get-RecentRunAdvice.ps1', 'TerminalFeedback.psm1')) {
            Test-Path (Join-Path $skill "scripts\$helper") -PathType Leaf | Should -BeTrue
        }
    }
}

Describe 'Native analyzer package' {
    It 'test:FactoryFeedback.NativeAnalyzerPackage resolves its installed guide and uses the packaged exact-ref reader and validator' {
        $root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1')
        $installed = Join-Path $TestDrive 'installed'
        Copy-NativePluginFixture -RepoRoot $root -Destination $installed -Name 'continue-implementation'
        $package = Join-Path $installed 'continue-implementation'
        $manifest = Get-Content (Join-Path $package 'plugin.json') -Raw | ConvertFrom-Json
        $catalog = Get-Content (Join-Path $root '.github\plugin\marketplace.json') -Raw | ConvertFrom-Json
        ($catalog.plugins | Where-Object name -CEQ $manifest.name).version | Should -BeExactly $manifest.version
        $agent = Join-Path $package 'agents\terminal-feedback-analyzer.agent.md'
        $link = [regex]::Match((Get-Content $agent -Raw), '\]\((?<target>[^)#]+)#analyzer\)')
        $link.Success | Should -BeTrue
        $guide = Join-Path (Split-Path $agent) $link.Groups['target'].Value
        (Get-Content $guide -Raw) | Should -Match '(?m)^## Analyzer$'

        $consumer = Join-Path $TestDrive 'consumer'
        $plan = 'docs/implementation-plans/standalone-2026-01-01-abc123-fixture/plan.md'
        $file = Join-Path $consumer $plan
        [void][IO.Directory]::CreateDirectory((Split-Path $file))
        Set-Content -LiteralPath $file -Value 'Committed fixture evidence.'
        git -C $consumer init -q && git -C $consumer add -- $plan &&
            git -C $consumer -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm evidence
        $LASTEXITCODE | Should -Be 0
        $commit = git -C $consumer rev-parse HEAD
        $ref = [pscustomobject]@{ Repo = 'owner'; Commit = $commit; Path = $plan }
        $missing = [pscustomobject]@{ Repo = 'owner'; Commit = $commit
            Path = $plan.Replace('plan.md', 'assets/decisions.md') }
        Set-Content -LiteralPath $file -Value 'Uncommitted fixture text.'

        $modulePath = Join-Path $package 'skills\ci\scripts\TerminalFeedback.psm1'
        $module = Import-Module $modulePath -Force -PassThru -DisableNameChecking
        try {
            foreach ($command in 'Read-CiFeedbackArtifact', 'Assert-CiFeedbackAssessment') {
                (Get-Command $command).Module.Path | Should -BeExactly $modulePath
            }
            $read = Read-CiFeedbackArtifact -Root $consumer -Reference $ref -GitSnapshot
            $read.Problem | Should -BeNullOrEmpty
            $read.Content.TrimEnd() | Should -BeExactly 'Committed fixture evidence.'
            $refusal = Read-CiFeedbackArtifact -Root $consumer -Reference $missing -GitSnapshot
            $refusal.Problem | Should -Match 'absent or unavailable at the snapshot'
            $refusal.Content | Should -BeNullOrEmpty

            $assessment = [pscustomobject]@{ Conclusion = 'no-change'; Cause = 'product'
                Reason = 'Fixture evidence does not warrant changing the workflow.'
                Evidence = @($ref); Proposal = ''; Replay = '' }
            { Assert-CiFeedbackAssessment -Assessment $assessment -Artifact @($ref) } | Should -Not -Throw
            $assessment.Evidence = @($missing)
            { Assert-CiFeedbackAssessment -Assessment $assessment -Artifact @($ref) } |
                Should -Throw '*unauthorized artifact*'
        }
        finally {
            Remove-Module -ModuleInfo $module
        }
    }
}
