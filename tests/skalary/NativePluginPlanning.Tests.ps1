#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'native planning and launch admission' {
    BeforeAll {
        $repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        $script:nativeNames = 'autopilot', 'continue-implementation', 'create-implementation-plan', 'design-review', 'code-review'
        $script:publisher = Join-Path $TestDrive 'publisher'
        $script:nativeRoot = Join-Path $script:publisher 'plugins'
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
        $script:nativeRevision = New-NativePublisherFixture -RepoRoot $repo -Publisher $script:publisher -Name $script:nativeNames
        $script:nativePlanner = Join-Path $script:nativeRoot 'create-implementation-plan\skills\cep\scripts\New-Plan.ps1'
        $script:nativeTemplate = Join-Path $script:nativeRoot 'create-implementation-plan\skills\cip\assets\plan-template.md'
    }

    It 'test:agreement-dispositions demonstrates packaged status and library choices with truthful App handback' {
        $demo = Join-Path $PSScriptRoot 'fixtures\Invoke-PlanningAgreementDemo.ps1'
        $result = & $demo -NativeRoot $script:nativeRoot -Consumer (Join-Path $TestDrive 'agreement-demo')
        $result.PendingBeforeSyntheticConfirmation | Should -BeTrue
        $result.StatusBefore | Should -BeExactly running
        $result.StatusAfterRefresh | Should -BeExactly complete
        $result.IsComplete | Should -BeTrue
        $result.Delivered | Should -Be @('REQ-1')
        $result.Alternative | Should -Be @('REQ-2')
        $result.Omitted | Should -Be @('REQ-3')
        $result.CompetingJournalDispositions | Should -Be 0
        @($result.Evidence | Where-Object Status -EQ failed).Count | Should -Be 2
        ($result.Evidence | Where-Object Marker -EQ 'test:status-refresh').Status | Should -BeExactly passed
        $result | ConvertTo-Json -Depth 6 | Write-Host
    }

    It 'test:agreement-compatibility preserves legacy reading and protects new agreement assets in real Git' {
        $consumer = Join-Path $TestDrive 'agreement-consumer'
        New-Item -ItemType Directory -Path $consumer | Out-Null
        git -C $consumer init -q
        $LASTEXITCODE | Should -Be 0
        $ci = Join-Path $script:nativeRoot 'continue-implementation\skills\ci\scripts\DirectWorkflow.psm1'
        $protocol = Get-Content -LiteralPath (
            Join-Path $script:nativeRoot 'create-implementation-plan\skills\cip\assets\decision-protocol.md'
        ) -Raw
        $protocol | Should -Match 'Existing confirmed plans without this agreement retain their\s+current behavior'
        $protocol | Should -Match 'no inferred priorities, new omission authority, criteria rewrite or forced migration'
        $protocol | Should -Match 'only during new planning or explicit scoped replanning'

        $created = & $script:nativePlanner -Title Agreement -Slug agreement -PlanId abc128 `
            -RepoRoot $consumer
        $planDir = Split-Path $created.PlanFile
        $requirements = Join-Path $planDir 'assets\requirements.md'
        $scaffold = Get-Content -LiteralPath $requirements -Raw
        $scaffold | Should -Match '\| ID \| Requirement \| Acceptance Criteria \| Phases/Steps \| Operator priority \|'
        $scaffold | Should -Match '(?m)^\| REQ-1 .*\| TBD \|\r?$'
        $scaffold | Should -Match 'TBD is pending, never an inferred Must or omission grant'
        Get-Content -LiteralPath (Join-Path $planDir 'assets\intent.md') -Raw |
            Should -Match 'Needed outcome and acceptable simpler alternatives: TBD'
        Get-Content -LiteralPath (Join-Path $planDir 'assets\decisions.md') -Raw |
            Should -Match 'applicable limits with source/owner'

        $legacy = & $script:nativePlanner -Title Legacy -Slug legacy -PlanId abc129 `
            -RepoRoot $consumer
        $legacyRequirements = Join-Path (Split-Path $legacy.PlanFile) 'assets\requirements.md'
        $fourColumns = @'
# Requirements

| ID | Requirement | Acceptance Criteria | Phases/Steps |
|----|-------------|---------------------|--------------|
| REQ-1 | Show status on refresh. | Observe refreshed status (`test:status-refresh`). | 1.1 |
'@
        Set-Content -LiteralPath $legacyRequirements -Value $fourColumns -NoNewline
        Confirm-NativeFixturePlan $legacy.PlanFile $consumer $script:nativeRoot
        $legacyBytes = [IO.File]::ReadAllBytes($legacyRequirements)
        Import-Module $ci -Force -DisableNameChecking
        (Test-PlanCriteriaBaseline -RepoRoot $consumer -PlanReference abc129).Status |
            Should -BeExactly ready
        $before = Get-PlanMetadata -Path $legacy.PlanFile -RepoRoot $consumer

        $replay = [regex]::Match($protocol,
            '(?s)### Disposable planning agreement replay\r?\n(?<body>.*?)## Planning follow-ups'
        ).Groups['body'].Value
        $table = @([regex]::Matches($replay, '(?m)^\|.*\|\r?$') |
                ForEach-Object { $_.Value.TrimEnd("`r") }) -join "`n"
        Set-Content -LiteralPath $requirements -Value "# Requirements`n`n$table" -NoNewline
        Set-Content -LiteralPath (Join-Path $planDir 'assets\decisions.md') -Value @'
# Decisions

- DEC-1: Fixture project instruction forbids new dependencies; its operator owns exceptions.
- DEC-2: Keep the current status UI. Refresh is accepted; realtime remains optional within DEC-1.
'@ -NoNewline
        Confirm-NativeFixturePlan $created.PlanFile $consumer $script:nativeRoot
        Import-Module $ci -Force -DisableNameChecking
        (Test-PlanCriteriaBaseline -RepoRoot $consumer -PlanReference abc128).Status |
            Should -BeExactly ready
        $agreement = Get-PlanMetadata -Path $created.PlanFile -RepoRoot $consumer
        @($agreement.Requirements.Keys).Count | Should -Be 3
        $agreement.Requirements['REQ-1'].Text | Should -Match 'delayed status is acceptable'
        $agreement.Requirements['REQ-1'].Steps | Should -BeExactly '1.1'
        $agreement.Requirements['REQ-1'].AcceptanceCriteria | Should -Match 'test:status-refresh'
        $agreement.Requirements['REQ-1'].Priority | Should -BeExactly Must
        @($agreement.Requirements['REQ-2'].Branches.Outcome) |
            Should -Be @('delivered', 'alternative', 'omitted')
        @($agreement.Requirements['REQ-3'].Branches.Outcome) | Should -Be @('delivered', 'omitted')
        $after = Get-PlanMetadata -Path $legacy.PlanFile -RepoRoot $consumer
        $after.Requirements['REQ-1'] | ConvertTo-Json -Compress |
            Should -BeExactly ($before.Requirements['REQ-1'] | ConvertTo-Json -Compress)
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($legacyRequirements)) |
            Should -BeExactly ([Convert]::ToBase64String($legacyBytes))
        (Test-PlanCriteriaBaseline -RepoRoot $consumer -PlanReference abc129).Status |
            Should -BeExactly ready

        foreach ($asset in @('requirements.md', 'decisions.md', 'intent.md')) {
            $path = Join-Path $planDir "assets\$asset"
            $bytes = [IO.File]::ReadAllBytes($path)
            try {
                if ($asset -eq 'requirements.md') {
                    $text = (Get-Content -LiteralPath $path -Raw).Replace('| Must |', '| Could |')
                    Set-Content -LiteralPath $path -Value $text -NoNewline
                }
                else {
                    Add-Content -LiteralPath $path -Value 'Unconfirmed agreement change.'
                }
                { Test-PlanCriteriaBaseline -RepoRoot $consumer -PlanReference abc128 } |
                    Should -Throw '*differs from Git-filtered baseline*'
            }
            finally { [IO.File]::WriteAllBytes($path, $bytes) }
        }
        (Test-PlanCriteriaBaseline -RepoRoot $consumer -PlanReference abc128).Status |
            Should -BeExactly ready
        @(git -C $consumer status --porcelain) | Should -BeNullOrEmpty
    }

    It 'test:NativePlugins.LaunchFolder checks the declared plan against its literal active folder before transport' {
        $consumer = Join-Path $TestDrive 'launch-folder-consumer'
        New-Item -ItemType Directory $consumer | Out-Null
        git -C $consumer init -q
        $plan = & $script:nativePlanner -Title 'Pilot' -Slug 'pilot' -PlanId abc127 -RepoRoot $consumer
        $planDir = Split-Path $plan.PlanFile
        Confirm-NativeFixturePlan $plan.PlanFile $consumer $script:nativeRoot
        $launcher = Join-Path $script:nativeRoot 'autopilot\scripts\launch.ps1'
        $arguments = @{ PlanSlug = (Split-Path $planDir -Leaf); Mode = 'ci-plan'; Runtime = 'container'
            NativePublisher = $script:publisher; NativeRevision = $script:nativeRevision
            NativeCompanions = ($script:nativeNames -join ',') }
        Push-Location $consumer
        try {
            # The next admission guard must refuse: this test supplies no token and starts no container.
            $output = @(& $launcher @arguments -ErrorAction Continue 2>&1)
            $LASTEXITCODE | Should -Be 42
            ($output -join "`n") | Should -Match 'Whole-container CI requires an explicit qualified run'
            Add-Content (Join-Path $planDir 'assets\decisions.md') 'Unconfirmed edit.'
            { & $launcher @arguments } | Should -Throw '*differs from Git-filtered baseline*'
        }
        finally { Pop-Location }
    }

    It 'test:NativePlugins.CleanConsumer.Planning runs native sibling planning, CI baseline and review helpers without a legacy install' {
        $consumer = Join-Path $TestDrive 'native-planning-consumer'
        New-Item -ItemType Directory -Path $consumer | Out-Null
        & git -C $consumer init -q
        $LASTEXITCODE | Should -Be 0
        Push-Location $consumer
        try {
            $created = & $script:nativePlanner -Title 'Native consumer' -Slug native-consumer `
                -PlanId abc123 -RepoRoot $consumer
            $planFile = $created.PlanFile
            Confirm-NativeFixturePlan $planFile $consumer $script:nativeRoot
            $ci = Join-Path $script:nativeRoot 'continue-implementation\skills\ci\scripts\DirectWorkflow.psm1'
            Import-Module $ci -Force -DisableNameChecking
            (Test-PlanCriteriaBaseline -RepoRoot $consumer -PlanReference abc123).Status |
                Should -BeExactly ready
            foreach ($name in @('code-review\skills\cr', 'design-review\skills\dr')) {
                Import-Module (Join-Path $script:nativeRoot "$name\scripts\DirectWorkflow.psm1") `
                    -Force -DisableNameChecking
                (Test-PlanCriteriaBaseline -RepoRoot $consumer -PlanReference abc123).Status |
                    Should -BeExactly ready
            }
            $review = Join-Path $script:nativeRoot 'code-review\agents\scripts\Get-ReviewScope.ps1'
            @(& $review -Mode paths -Paths docs -RepoRoot $consumer) |
                Should -Contain ([System.IO.Path]::GetRelativePath($consumer, $planFile).Replace('\', '/'))
            Test-Path (Join-Path $consumer '.github') | Should -BeFalse
            Test-Path (Join-Path $consumer 'plugins') | Should -BeFalse
            Test-Path (Join-Path $consumer 'scripts\skalary') | Should -BeFalse
        }
        finally {
            Pop-Location
        }
    }

    It 'test:NativePlugins.CleanConsumer.MissingHelper refuses a missing native template instead of finding the authoring checkout' {
        $consumer = Join-Path $TestDrive 'native-missing-consumer'
        New-Item -ItemType Directory -Path $consumer | Out-Null
        $bytes = [System.IO.File]::ReadAllBytes($script:nativeTemplate)
        try {
            Remove-Item -LiteralPath $script:nativeTemplate
            {
                & $script:nativePlanner -Title Missing -Slug missing -PlanId abc124 -RepoRoot $consumer
            } | Should -Throw '*Plan template not found*'
            @(Get-ChildItem (Join-Path $consumer 'docs\implementation-plans') -Filter plan.md -Recurse -ErrorAction Ignore) |
                Should -BeNullOrEmpty
            Test-Path (Join-Path $consumer '.github') | Should -BeFalse
        }
        finally {
            [System.IO.File]::WriteAllBytes($script:nativeTemplate, $bytes)
        }
    }

    It 'test:NativePlugins.CleanConsumer.Reload reads the current native template on a fresh invocation' {
        $consumer = Join-Path $TestDrive 'native-reload-consumer'
        New-Item -ItemType Directory -Path $consumer | Out-Null
        $bytes = [System.IO.File]::ReadAllBytes($script:nativeTemplate)
        try {
            & $script:nativePlanner -Title Before -Slug before -PlanId abc125 -RepoRoot $consumer | Out-Null
            Add-Content -LiteralPath $script:nativeTemplate -Value '<!-- native-template-revision: updated -->'
            & $script:nativePlanner -Title After -Slug after -PlanId abc126 -RepoRoot $consumer | Out-Null
            $plans = Join-Path $consumer 'docs\implementation-plans'
            $before = Get-ChildItem $plans -Directory -Filter '*abc125*'
            $after = Get-ChildItem $plans -Directory -Filter '*abc126*'
            Get-Content (Join-Path $before.FullName 'plan.md') -Raw |
                Should -Not -Match 'native-template-revision: updated'
            Get-Content (Join-Path $after.FullName 'plan.md') -Raw |
                Should -Match 'native-template-revision: updated'
            Test-Path (Join-Path $consumer '.github') | Should -BeFalse
        }
        finally {
            [System.IO.File]::WriteAllBytes($script:nativeTemplate, $bytes)
        }
    }
}
