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
