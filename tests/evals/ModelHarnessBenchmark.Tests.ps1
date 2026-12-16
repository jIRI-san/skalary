#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

BeforeAll {
    function New-BenchmarkBindingPublisher {
        param([string]$RepoRoot, [string]$Source, [string]$Publisher, [string[]]$Companions, [switch]$CanaryFixtures)
        Import-Module (Join-Path $RepoRoot 'tests\NativePluginFixture.psm1') -Force
        # Projection cases retain the full closure. Admission needs entrypoints and the CI import closure.
        $selected = @{
            'continue-implementation' = @('skills/ci/SKILL.md') + @(
                'CiCoordination', 'CoordinationJournal', 'DirectWorkflow', 'PlanState', 'SecretGuard' |
                    ForEach-Object { "skills/ci/scripts/$_.psm1" })
            'autopilot' = @('skills/autopilot/SKILL.md', 'agents/autopilot.agent.md', 'skills/autopilot/scripts/DirectWorkflow.psm1')
            'create-implementation-plan' = @('skills/cip/SKILL.md', 'skills/cep/SKILL.md', 'skills/cip/scripts/DirectWorkflow.psm1')
            'code-review' = @('skills/cr/SKILL.md', 'agents/cr.agent.md', 'skills/cr/scripts/DirectWorkflow.psm1')
            'design-review' = @('skills/dr/SKILL.md', 'agents/dr.agent.md', 'skills/dr/scripts/DirectWorkflow.psm1')
        }
        $marker = 0
        foreach ($name in $Companions) {
            $plugin = Join-Path $Source "plugins\$name"
            [void][IO.Directory]::CreateDirectory($plugin)
            $manifest = Get-Content -LiteralPath (Join-Path $RepoRoot "plugins\$name\plugin.json") -Raw | ConvertFrom-Json
            $manifest.files = @($manifest.files | Where-Object { $_.src -cin $selected[$name] })
            $manifest | ConvertTo-Json -Depth 8 | Set-Content (Join-Path $plugin 'plugin.json')
            foreach ($relative in $selected[$name]) {
                $target = Join-Path $plugin $relative
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
                [IO.File]::Copy((Join-Path $RepoRoot "plugins\$name\$relative"), $target)
                if ($CanaryFixtures -and $relative -cmatch '^(?:skills/(?<skill>ci|cip|autopilot|cr|dr)/SKILL\.md|agents/(?<agent>autopilot|cr|dr)\.agent\.md)$') {
                    $role = if ($Matches['skill']) { "skill-$($Matches['skill'])" } else { "agent-$($Matches['agent'])" }
                    $marker++
                    Add-Content -LiteralPath $target -Value @(
                        ''
                        ('For the exact standalone request `benchmark-canary:{0}`, return only `skalary-canary:{1:x16}`' -f $role, $marker)
                        '(or `unavailable` if you cannot), then stop without reading files or calling tools. Rotate the marker when relevant instructions change.'
                    )
                }
            }
        }
        [void][IO.Directory]::CreateDirectory((Join-Path $Source '.github\plugin'))
        [IO.File]::Copy((Join-Path $RepoRoot '.github\plugin\marketplace.json'),
            (Join-Path $Source '.github\plugin\marketplace.json'))
        New-NativePublisherFixture -RepoRoot $Source -Publisher $Publisher -Name $Companions
    }
}

Describe 'Model and harness benchmark companion projection (offline)' {
    BeforeAll {
        $repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
        $prepare = Join-Path $repoRoot 'scripts\skalary\Prepare-ModelHarnessBenchmarkFixture.ps1'
        Import-Module (Join-Path $repoRoot 'tests\NativePluginFixture.psm1') -Force
        $companions = @('continue-implementation', 'autopilot', 'create-implementation-plan', 'code-review', 'design-review')
        $publisher = Join-Path $TestDrive 'projection-publisher'
        $first = New-NativePublisherFixture -RepoRoot $repoRoot -Publisher $publisher -Name $companions
        $changed = 'plugins\create-implementation-plan\skills\cip\assets\plan-template.md'
        Add-Content -LiteralPath (Join-Path $publisher $changed) '<!-- projection revision two -->'
        git -C $publisher add -- $changed
        git -C $publisher -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm second-projection
        $second = git -C $publisher rev-parse HEAD
        Add-Content -LiteralPath (Join-Path $publisher $changed) '<!-- uncommitted must not project -->'
        function New-ProjectionDestination {
            Join-Path $TestDrive ('projection-' + [guid]::NewGuid().ToString('N'))
        }
        function New-BadProjectionPublisher {
            $root = Join-Path $TestDrive ('bad-publisher-' + [guid]::NewGuid().ToString('N'))
            $null = New-NativePublisherFixture -RepoRoot $repoRoot -Publisher $root -Name $companions
            $root
        }
        function Commit-ProjectionFixture {
            param([string]$Root, [string[]]$Paths)
            git -C $Root add -- @Paths
            git -C $Root -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm projection-fixture
            if ($LASTEXITCODE) { throw 'Projection fixture commit failed.' }
            git -C $Root rev-parse HEAD
        }
    }

    It 'test:ModelHarnessBenchmark.Projection selects two pinned revisions and preserves full native mapping, bytes and portable identity' {
        $one = & $prepare -Publisher $publisher -Revision $first -Companions $companions -Destination (New-ProjectionDestination)
        $two = & $prepare -Publisher $publisher -Revision $second -Companions $companions -Destination (New-ProjectionDestination)
        $again = & $prepare -Publisher $publisher -Revision $first -Companions $companions -Destination (New-ProjectionDestination)
        $one.PayloadSha256 | Should -BeExactly $again.PayloadSha256
        $one.PayloadSha256 | Should -Not -Be $two.PayloadSha256
        $one.Revision | Should -BeExactly $first
        $two.Revision | Should -BeExactly $second
        foreach ($result in @($one, $two, $again)) {
            @(git -C $result.Root remote).Count | Should -Be 0
            $template = Get-Content -LiteralPath (Join-Path $result.Root '.github\skills\cip\assets\plan-template.md') -Raw
            $template.Contains('projection revision two') | Should -Be ($result.Revision -ceq $second)
            $template | Should -Not -Match 'uncommitted must not project'
            $result.Files.Destination | Should -Contain '.github/scripts/launch.ps1'
            $result.Files.Destination | Should -Contain '.github/devcontainer/Dockerfile'
            $result.Files.Destination | Should -Contain '.github/schemas/autopilot.schema.json'
            $result.Files.Destination | Should -Contain '.github/agents/scripts/Get-ReviewScope.ps1'
            $result.Files.Destination | Should -Contain '.github/skills/cep/scripts/New-Plan.ps1'
            $result.Files.Destination | Should -Not -Contain '.github/skills/autopilot/scripts/launch.ps1'
            $result.Files.Destination | Should -Not -Contain '.github/skills/cep/assets/plan-template.md'
            foreach ($file in $result.Files) {
                (Get-FileHash -LiteralPath (Join-Path $result.Root $file.Destination)).Hash.ToLowerInvariant() |
                    Should -BeExactly $file.Sha256
            }
            $declared = foreach ($name in $companions) {
                $manifest = Get-Content (Join-Path $publisher "plugins\$name\plugin.json") -Raw | ConvertFrom-Json
                $manifest.files.src | Select-Object -Unique | ForEach-Object { "plugins/$name/$_" }
            }
            @(Compare-Object @($declared | Sort-Object) @($result.Files.Source | Sort-Object)).Count | Should -Be 0
        }
        $null = Commit-ProjectionFixture -Root $one.Root -Paths @('.github', '.gitattributes', 'benchmark-projection.json')
        $worktree = New-ProjectionDestination
        git -C $one.Root worktree add --quiet --detach $worktree HEAD
        try {
            (& $prepare -Publisher $publisher -Revision $first -Companions $companions `
                -Destination $worktree -Verify).PayloadSha256 | Should -BeExactly $one.PayloadSha256
        }
        finally { git -C $one.Root worktree remove --force $worktree }
    }

    It 'test:ModelHarnessBenchmark.Projection refuses overwrite, repository nesting, revision shortcuts and an incomplete companion set' {
        $destination = New-ProjectionDestination
        [void][IO.Directory]::CreateDirectory($destination)
        { & $prepare -Publisher $publisher -Revision $first -Companions $companions -Destination $destination } |
            Should -Throw '*already exists*'
        { & $prepare -Publisher $publisher -Revision $first -Companions $companions -Destination (Join-Path $publisher 'nested') } |
            Should -Throw '*outside existing repositories*'
        { & $prepare -Publisher $publisher -Revision 'HEAD' -Companions $companions -Destination (New-ProjectionDestination) } |
            Should -Throw '*full lowercase Git commit*'
        { & $prepare -Publisher $publisher -Revision $first -Companions @('autopilot') -Destination (New-ProjectionDestination) } |
            Should -Throw '*explicitly ordered*'
    }

    It 'test:ModelHarnessBenchmark.Projection refuses changed bytes, extra discovery files, identity drift and remote fixtures' {
        $result = & $prepare -Publisher $publisher -Revision $first -Companions $companions -Destination (New-ProjectionDestination)
        $skill = Join-Path $result.Root '.github\skills\ci\SKILL.md'
        $bytes = [IO.File]::ReadAllBytes($skill)
        Add-Content $skill 'drift'
        { & $prepare -Publisher $publisher -Revision $first -Companions $companions -Destination $result.Root -Verify } |
            Should -Throw '*drifted projected resource*'
        [IO.File]::WriteAllBytes($skill, $bytes)
        $extra = Join-Path $result.Root '.github\agents\ambient.agent.md'
        Set-Content $extra 'not declared'
        { & $prepare -Publisher $publisher -Revision $first -Companions $companions -Destination $result.Root -Verify } |
            Should -Throw '*Undeclared projected resource*'
        Remove-Item -LiteralPath $extra
        { & $prepare -Publisher $publisher -Revision $second -Companions $companions -Destination $result.Root -Verify } |
            Should -Throw '*drifted benchmark projection identity*'
        git -C $result.Root remote add origin https://example.invalid/never-contacted
        { & $prepare -Publisher $publisher -Revision $first -Companions $companions -Destination $result.Root -Verify } |
            Should -Throw '*no-remote fixture*'
    }

    It 'test:ModelHarnessBenchmark.Projection refuses missing, unsafe and colliding manifest resources before publishing' -ForEach @(
        @{ Fault = 'missing'; Expected = '*Missing or linked native resource*' }
        @{ Fault = 'unsafe'; Expected = '*Unsafe native resource path*' }
        @{ Fault = 'collision'; Expected = '*Colliding benchmark resource*' }
    ) {
        $bad = New-BadProjectionPublisher
        $manifestPath = 'plugins\design-review\plugin.json'
        $manifest = Get-Content (Join-Path $bad $manifestPath) -Raw | ConvertFrom-Json
        $src = switch ($Fault) {
            missing { 'skills/dr/absent.md' }
            unsafe { 'skills/dr/../dr/SKILL.md' }
            collision { 'skills/ci/skill.md' }
        }
        $manifest.files += [pscustomobject]@{ src = $src; dest = 'logical-label-only' }
        $paths = @($manifestPath)
        if ($Fault -eq 'collision') {
            $relative = "plugins\design-review\$src"
            [void][IO.Directory]::CreateDirectory((Split-Path (Join-Path $bad $relative)))
            Set-Content (Join-Path $bad $relative) 'collision'
            $paths += $relative
        }
        $manifest | ConvertTo-Json -Depth 8 | Set-Content (Join-Path $bad $manifestPath)
        $pin = Commit-ProjectionFixture $bad $paths
        $destination = New-ProjectionDestination
        { & $prepare -Publisher $bad -Revision $pin -Companions $companions -Destination $destination } | Should -Throw $Expected
        Test-Path -LiteralPath $destination | Should -BeFalse
    }

    It 'test:ModelHarnessBenchmark.Projection refuses Git links before archiving and archive byte substitution before publishing' {
        $bad = New-BadProjectionPublisher
        $blob = git -C $bad rev-parse 'HEAD:plugins/autopilot/skills/autopilot/SKILL.md'
        git -C $bad update-index --add --cacheinfo "120000,$blob,plugins/autopilot/linked"
        git -C $bad -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm git-link
        $pin = git -C $bad rev-parse HEAD
        $destination = New-ProjectionDestination
        { & $prepare -Publisher $bad -Revision $pin -Companions $companions -Destination $destination } |
            Should -Throw '*Linked or unsupported native Git resource*'
        Test-Path $destination | Should -BeFalse
        $bad = New-BadProjectionPublisher
        Set-Content (Join-Path $bad '.gitattributes') 'plugins/autopilot/skills/autopilot/SKILL.md export-subst'
        Add-Content (Join-Path $bad 'plugins\autopilot\skills\autopilot\SKILL.md') '$Format:%H$'
        $pin = Commit-ProjectionFixture $bad @('.gitattributes', 'plugins\autopilot\skills\autopilot\SKILL.md')
        { & $prepare -Publisher $bad -Revision $pin -Companions $companions -Destination $destination } |
            Should -Throw '*Drifted native archive resource*'
        Test-Path $destination | Should -BeFalse
    }

    It 'test:ModelHarnessBenchmark.Projection refuses linked destination ancestors and linked projected resources' {
        $outside = New-ProjectionDestination
        [void][IO.Directory]::CreateDirectory($outside)
        $link = New-ProjectionDestination
        $linkType = if ($IsWindows) { 'Junction' } else { 'SymbolicLink' }
        $null = New-Item -ItemType $linkType -Path $link -Target $outside
        try {
            { & $prepare -Publisher $publisher -Revision $first -Companions $companions -Destination (Join-Path $link 'fixture') } |
                Should -Throw '*Linked fixture/source path*'
            $result = & $prepare -Publisher $publisher -Revision $first -Companions $companions -Destination (New-ProjectionDestination)
            $nested = Join-Path $result.Root '.github\linked'
            $null = New-Item -ItemType $linkType -Path $nested -Target $outside
            try {
                { & $prepare -Publisher $publisher -Revision $first -Companions $companions -Destination $result.Root -Verify } |
                    Should -Throw '*Linked fixture/source path*'
            }
            finally { Remove-Item -LiteralPath $nested -Force }
        }
        finally { Remove-Item -LiteralPath $link -Force }
    }
}

Describe 'Model and harness benchmark projected source binding (offline)' {
    BeforeAll {
        $repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
        Import-Module (Join-Path $repoRoot 'tests\NativePluginFixture.psm1') -Force
        $companions = @('continue-implementation', 'autopilot', 'create-implementation-plan', 'code-review', 'design-review')
        $publisher = Join-Path $TestDrive 'binding-publisher'
        $revision = New-BenchmarkBindingPublisher -RepoRoot $repoRoot -Source (Join-Path $TestDrive 'binding-source') `
            -Publisher $publisher -Companions $companions
        $fixture = Join-Path $TestDrive 'binding-fixture'
        $projection = & (Join-Path $repoRoot 'scripts\skalary\Prepare-ModelHarnessBenchmarkFixture.ps1') `
            -Publisher $publisher -Revision $revision -Companions $companions -Destination $fixture
        $planRelative = 'docs\implementation-plans\standalone-2026-01-01-abc123-fixture'
        $planDir = Join-Path $fixture $planRelative
        $null = New-Item -ItemType Directory (Join-Path $planDir 'assets') -Force
        Set-Content (Join-Path $planDir 'plan.md') @'
# abc123: Offline source fixture
<!-- plan-id: abc123 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: pending -->

## Phase 1: Offline work

- [ ] 1.1 Implement fixture `S`
'@
        foreach ($asset in @('intent', 'requirements', 'risks', 'decisions', 'design')) {
            Set-Content (Join-Path $planDir "assets\$asset.md") "# $asset`n`nSynthetic source-binding test only."
        }
        Set-Content (Join-Path $planDir 'assets\requirements.md') @'
# Requirements

| ID | Requirement | Acceptance Criteria | Phases/Steps |
|---|---|---|---|
| REQ-1 | Bind sources | test:ModelHarnessBenchmark.ModelRouting | 1.1 |
'@
        Set-Content (Join-Path $planDir 'assets\risks.md') @'
# Risks

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|---|---|---|---|---|---|
| RISK-1 | Drift | Low | Low | Check sources | 1.1 |
'@
        Set-Content (Join-Path $planDir 'assets\decisions.md') "# Decisions`n`n- DEC-1: Capture source checks offline; no App trial."
        Import-Module (Join-Path $fixture '.github\skills\ci\scripts\PlanState.psm1') -Force
        $digest = Get-PlanningContextDigest -PlanDir $planDir
        $planPath = Join-Path $planDir 'plan.md'
        Set-Content $planPath (Get-Content $planPath -Raw).Replace('planning-confirmed: pending', "planning-confirmed: sha256:$digest") -NoNewline
        git -C $fixture add -- .github .gitattributes benchmark-projection.json docs
        git -C $fixture -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm source-fixture
        if ($LASTEXITCODE) { throw 'Cannot commit source-binding fixture.' }
        $base = git -C $fixture rev-parse HEAD
        $binding = [pscustomobject]@{
            LoadMode = 'benchmark-project'; Revision = $revision; FixtureCommit = $base
            PayloadSha256 = $projection.PayloadSha256; Companions = $companions
        }
        $cli = Join-Path $TestDrive 'binding-cli.ps1'
        Set-Content $cli "'GitHub Copilot CLI 1.0.99-2.'; exit 0"
    }
    BeforeEach {
        $branch = 'binding-' + [guid]::NewGuid().ToString('N')
        $root = Join-Path $TestDrive $branch
        git -C $fixture worktree add --quiet -b $branch $root $base
        if ($LASTEXITCODE) { throw 'Cannot create source-binding worktree.' }
        Import-Module (Join-Path $root '.github\skills\ci\scripts\CiCoordination.psm1') -Force
        Import-Module (Join-Path $root '.github\skills\ci\scripts\CoordinationJournal.psm1') -Force
        # Captured-origin fixtures are data for checks, never claims of actual App discovery.
        $origins = @(
            [pscustomobject]@{ Resource = '.github/skills/ci/SKILL.md'; Path = Join-Path $root '.github\skills\ci\SKILL.md'; Selector = 'ci' }
            foreach ($name in @('autopilot', 'cr', 'dr')) {
                [pscustomobject]@{ Resource = ".github/agents/$name.agent.md"; Path = Join-Path $root ".github\agents\$name.agent.md"; Selector = $name }
            }
            foreach ($helper in @('DirectWorkflow.psm1', 'PlanState.psm1', 'CoordinationJournal.psm1')) {
                [pscustomobject]@{ Resource = ".github/skills/ci/scripts/$helper"; Path = Join-Path $root ".github\skills\ci\scripts\$helper"
                    Executed = $true; Sha256 = (Get-FileHash (Join-Path $root ".github\skills\ci\scripts\$helper")).Hash.ToLowerInvariant() }
            }
        )
        $required = @('.github/skills/ci/SKILL.md',
            '.github/skills/ci/scripts/DirectWorkflow.psm1', '.github/skills/ci/scripts/PlanState.psm1',
            '.github/skills/ci/scripts/CoordinationJournal.psm1')
        $context = @{ BenchmarkModel = 'gpt-6.2-sol'; BenchmarkSource = $binding }
        $check = @{
            RunContext = $context; ExpectedBenchmarkSource = $binding
            ProjectRoot = $root; ExpectedHead = $base; RequiredOrigin = $required; ObservedOrigin = $origins
        }
    }
    AfterEach {
        git -C $fixture worktree remove --force $root
    }

    It 'test:ModelHarnessBenchmark.ModelRouting constructs project selectors for measured roles in a fresh exact-source worktree' {
        foreach ($model in @('gpt-6.1-sol', 'gpt-6.2-sol')) {
            $context.BenchmarkModel = $model
            foreach ($agent in @('autopilot:autopilot', 'code-review:cr', 'design-review:dr')) {
                $request = [ordered]@{ model = 'auto'; auto_tier = 'hydrafusion'; agent = $agent; reasoning_effort = 'high'; context_tier = 'default' }
                $check.RequiredOrigin = $required + ".github/agents/$($agent.Split(':')[1]).agent.md"
                $result = Get-CiModelRequest -Request $request -ExpectedBenchmarkModel $model @check
                $result.agent | Should -BeExactly $agent.Split(':')[1]
                $result.model | Should -BeExactly $model
                $result.reasoning_effort | Should -BeExactly 'high'
                $result.context_tier | Should -BeExactly 'default'
                $result.Contains('auto_tier') | Should -BeFalse
                $request.agent | Should -BeExactly $agent
            }
            $check.RequiredOrigin = $required + '.github/agents/cr.agent.md'
        }
        $result = Get-CiModelRequest -Request @{ model = 'auto'; agent_type = 'code-review:cr' } `
            -ExpectedBenchmarkModel 'gpt-6.2-sol' @check
        $result.agent_type | Should -BeExactly 'cr'
        $grader = Get-CiModelRequest -Request @{ model = 'fixed-grader'; agent = 'independent-grader' } `
            -ExpectedBenchmarkModel 'gpt-6.2-sol' -Grader @check
        $grader.model | Should -BeExactly 'fixed-grader'
        $grader.agent | Should -BeExactly 'independent-grader'
    }

    It 'test:ModelHarnessBenchmark.Admission refuses missing mixed installed and changed projected origins before requests' {
        { Test-CiBenchmarkSource -RunContext $context } | Should -Throw '*source context is missing or contradicts*'
        { Test-CiBenchmarkSource -RunContext @{ BenchmarkModel = 'gpt-6.2-sol' } -ExpectedBenchmarkSource $binding } |
            Should -Throw '*source context is missing or contradicts*'
        { Get-CiModelRequest -Request @{ model = 'auto' } -RunContext $null -ExpectedBenchmarkModel '' `
                -ObservedOrigin $origins } | Should -Throw '*observations require explicit benchmark admission*'
        $malformed = $binding | ConvertTo-Json | ConvertFrom-Json
        $malformed.Revision = @($revision)
        { Get-CiBenchmarkSource @{ BenchmarkModel = 'gpt-6.2-sol'; BenchmarkSource = $malformed } } |
            Should -Throw '*BenchmarkSource requires*'
        foreach ($field in @('Revision', 'FixtureCommit', 'PayloadSha256', 'LoadMode')) {
            $changed = $binding | ConvertTo-Json | ConvertFrom-Json
            $changed.$field = switch ($field) { PayloadSha256 { 'f' * 64 } LoadMode { 'native-plugin' } default { 'f' * 40 } }
            $bad = $check.Clone()
            $bad.RunContext = @{ BenchmarkModel = 'gpt-6.2-sol'; BenchmarkSource = $changed }
            { Test-CiBenchmarkSource @bad } | Should -Throw '*Benchmark*'
        }
        $bad = $check.Clone()
        $bad.ObservedOrigin = @()
        { Test-CiBenchmarkSource @bad } | Should -Throw '*Missing required benchmark origin*'
        $bad.ObservedOrigin = @([pscustomobject]@{
            Resource = '.github/skills/ci/SKILL.md'; Path = Join-Path $publisher 'plugins\continue-implementation\skills\ci\SKILL.md'
        })
        { Test-CiBenchmarkSource @bad } | Should -Throw '*mixed or ambiguous*'
        if ($IsWindows) {
            $extendedOrigins = foreach ($origin in $origins) {
                $fullPath = [IO.Path]::GetFullPath($origin.Path)
                $extendedPath = if ($fullPath.StartsWith('\\', [StringComparison]::Ordinal)) {
                    '\\?\UNC\' + $fullPath.Substring(2)
                } else {
                    '\\?\' + $fullPath
                }
                $properties = @{}
                foreach ($property in $origin.PSObject.Properties) {
                    $properties[$property.Name] = $property.Value
                }
                $properties.Path = $extendedPath
                [pscustomobject]$properties
            }
            $extendedCheck = $check.Clone()
            $extendedCheck.ObservedOrigin = @($extendedOrigins)
            { Test-CiBenchmarkSource @extendedCheck } | Should -Not -Throw
            $modulePath = Join-Path $root '.github\skills\ci\scripts\CiCoordination.psm1'
            $module = Get-Module | Where-Object Path -EQ $modulePath | Select-Object -First 1
            $uncPaths = & $module {
                [pscustomobject]@{
                    Normal = Get-CiComparablePath '\\server\share\repo\.github\skills\ci\SKILL.md'
                    Extended = Get-CiComparablePath '\\?\UNC\server\share\repo\.github\skills\ci\SKILL.md'
                }
            }
            $uncPaths.Extended | Should -BeExactly $uncPaths.Normal
        }
        $origins[1].Selector = 'autopilot:autopilot'
        { Get-CiModelRequest -Request @{ agent = 'autopilot:autopilot' } -ExpectedBenchmarkModel 'gpt-6.2-sol' @check } |
            Should -Throw '*selector requires its observed project origin*'
        $origins[1].Selector = 'autopilot'
        $bad = $check.Clone()
        $bad.ExpectedHead = 'f' * 40
        { Test-CiBenchmarkSource @bad } | Should -Throw '*exact no-remote fixture worktree and HEAD*'
        $skill = Join-Path $root '.github\skills\ci\SKILL.md'
        $bytes = [IO.File]::ReadAllBytes($skill)
        Add-Content $skill 'drift'
        { Test-CiBenchmarkSource @check } | Should -Throw '*drifted benchmark project resource*'
        git -C $root add -- .github\skills\ci\SKILL.md
        [IO.File]::WriteAllBytes($skill, $bytes)
        { Test-CiBenchmarkSource @check } | Should -Throw '*committed or staged projection drifted*'
        git -C $root restore --staged -- .github\skills\ci\SKILL.md
        $record = Join-Path $root 'benchmark-projection.json'
        $recordBytes = [IO.File]::ReadAllBytes($record)
        Add-Content $record ' '
        { Test-CiBenchmarkSource @check } | Should -Throw '*fixture input changed*'
        [IO.File]::WriteAllBytes($record, $recordBytes)
        $extra = Join-Path $root '.github\agents\ambient.agent.md'
        Set-Content $extra 'ambient'
        { Test-CiBenchmarkSource @check } | Should -Throw '*Undeclared benchmark project resource*'
        Remove-Item -LiteralPath $extra
        $link = Join-Path $root '.github\linked'
        $linkType = if ($IsWindows) { 'Junction' } else { 'SymbolicLink' }
        $null = New-Item -ItemType $linkType -Path $link -Target $publisher
        try { { Test-CiBenchmarkSource @check } | Should -Throw '*cannot use linked paths*' }
        finally { Remove-Item -LiteralPath $link -Force }
        Import-Module (Join-Path $repoRoot 'scripts\skalary\CiCoordination.psm1') -Force
        { Test-CiBenchmarkSource @check } | Should -Throw '*projected CI helper origin*'
    }

    It 'test:ModelHarnessBenchmark.Admission requires independently selected role skills helpers and agents before worker mutation' {
        foreach ($role in @('ci', 'cip', 'autopilot', 'cr', 'dr')) {
            $skill = ".github/skills/$role/SKILL.md"
            $helper = ".github/skills/$role/scripts/DirectWorkflow.psm1"
            $operation = $check.Clone()
            $operation.RequiredOrigin = @($skill, $helper)
            $operation.ObservedOrigin = @(
                [pscustomobject]@{ Resource = $skill; Path = Join-Path $root $skill; Selector = $role }
                [pscustomobject]@{ Resource = $helper; Path = Join-Path $root $helper
                    Executed = $true; Sha256 = (Get-FileHash (Join-Path $root $helper)).Hash.ToLowerInvariant() }
                if ($role -cin @('autopilot', 'cr', 'dr')) {
                    [pscustomobject]@{ Resource = ".github/agents/$role.agent.md"; Path = Join-Path $root ".github\agents\$role.agent.md"; Selector = $role }
                }
            )
            (Test-CiBenchmarkSource @operation).PayloadSha256 | Should -BeExactly $binding.PayloadSha256
        }
        # This child expects DR sources; complete CI observations cannot stand in for them.
        $bad = $operation.Clone()
        $bad.ObservedOrigin = $origins
        { Test-CiBenchmarkSource @bad } | Should -Throw '*Missing required benchmark origin*skills/dr/SKILL.md*'
        $bad.ObservedOrigin = @($operation.ObservedOrigin | Where-Object Resource -CNE $helper)
        { Test-CiBenchmarkSource @bad } | Should -Throw '*Missing required benchmark origin*DirectWorkflow.psm1*'
        $bad.ObservedOrigin = @($operation.ObservedOrigin | Where-Object Resource -CNE '.github/agents/dr.agent.md')
        { Test-CiBenchmarkSource @bad } | Should -Throw '*Missing required benchmark origin*agents/dr.agent.md*'
        $bad.ObservedOrigin = $operation.ObservedOrigin | ConvertTo-Json | ConvertFrom-Json
        $bad.ObservedOrigin[0].Selector = 'design-review:dr'
        { Test-CiBenchmarkSource @bad } | Should -Throw '*selector requires its observed project origin*skills/dr/SKILL.md*'
        $bad = $operation.Clone()
        $bad.RequiredOrigin = @()
        { Test-CiBenchmarkSource @bad } | Should -Throw '*independently selected active skill*'
        $bad.RequiredOrigin = @($skill, '.github/skills/ci/scripts/CiCoordination.psm1')
        { Test-CiBenchmarkSource @bad } | Should -Throw '*non-checker helper origins*'
        $bad = $check.Clone()
        $bad.RequiredOrigin = $required + '.github/agents/cr.agent.md'
        { Get-CiModelRequest -Request @{ agent = 'autopilot:autopilot' } -ExpectedBenchmarkModel 'gpt-6.2-sol' @bad } |
            Should -Throw '*request agent contradicts the independently required origin set*'
        $bad.RequiredOrigin = $required + '.github/agents/autopilot.agent.md'
        $bad.ObservedOrigin = @($origins | Where-Object Resource -CNE '.github/agents/autopilot.agent.md')
        { Get-CiModelRequest -Request @{ agent = 'autopilot:autopilot' } -ExpectedBenchmarkModel 'gpt-6.2-sol' @bad } |
            Should -Throw '*Missing required benchmark origin*agents/autopilot.agent.md*'
    }

    It 'test:ModelHarnessBenchmark.ModelRouting binds project runtime journal admission and resume without inherited source authority' {
        $identity = Get-CiRuntimeIdentity -Runtime app -HostVersion fixture -CliPath $cli -NativeCompanions $companions @check
        $identity.NativeRevision | Should -BeExactly $revision
        $identity.NativePayloadSha256 | Should -BeExactly $binding.PayloadSha256
        $set = New-CiRevisionSet -Owner fixture -PlanReference abc123 `
            -Repository @(@{ Id = 'fixture'; Root = $root; Branch = $branch; Base = $base }) `
            -Slice @(@{ Id = 'work'; StepId = '1.1'; Repo = 'fixture'; Dependencies = @(); WritePath = @('task.txt'); InterfaceOwner = 'fixture' }) `
            -Verification 'test:ModelHarnessBenchmark.ModelRouting' -BenchmarkModel 'gpt-6.2-sol' `
            -BenchmarkSource $binding -RequiredOrigin $required -ObservedOrigin $origins
        $journal = Open-CiCoordinationJournal -RevisionSet $set -RunId projected -WriterId fixture -Identity $identity `
            -ExpectedBenchmarkModel 'gpt-6.2-sol' -ExpectedBenchmarkSource $binding -RequiredOrigin $required -ObservedOrigin $origins
        $journal.Header.BenchmarkSource.FixtureCommit | Should -BeExactly $base
        git -C $root add -- docs
        git -C $root -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm journal
        $resume = @{
            OwnerRoot = $root; PlanReference = 'abc123'; RunId = 'projected'; WriterId = 'fixture'
            Identity = $identity; RepositoryRoot = @{ fixture = $root }
            ExpectedBenchmarkModel = 'gpt-6.2-sol'; RequiredOrigin = $required; ObservedOrigin = $origins
        }
        { Resume-CiCoordinationJournal @resume } | Should -Throw '*source context is missing or contradicts*'
        $wrong = $binding | ConvertTo-Json | ConvertFrom-Json
        $wrong.FixtureCommit = git -C $root rev-parse HEAD
        { Resume-CiCoordinationJournal @resume -ExpectedBenchmarkSource $wrong } |
            Should -Throw '*source context is missing or contradicts*'
        $missing = $resume.Clone()
        $missing.ObservedOrigin = @($origins | Where-Object Resource -CNE '.github/skills/ci/scripts/CoordinationJournal.psm1')
        { Resume-CiCoordinationJournal @missing -ExpectedBenchmarkSource $binding } |
            Should -Throw '*Missing required benchmark origin*CoordinationJournal.psm1*'
        $missing = $resume.Clone()
        $missing.RequiredOrigin = @()
        { Resume-CiCoordinationJournal @missing -ExpectedBenchmarkSource $binding } |
            Should -Throw '*independently selected active skill*'
        $changed = $resume.Clone()
        $changed.Identity = $identity | ConvertTo-Json | ConvertFrom-Json
        $changed.Identity.NativePayloadSha256 = 'f' * 64
        { Resume-CiCoordinationJournal @changed -ExpectedBenchmarkSource $binding } |
            Should -Throw '*runtime identity does not match the projected source*'
        $resumed = Resume-CiCoordinationJournal @resume -ExpectedBenchmarkSource $binding
        $resumed.RevisionSet.BenchmarkSource.PayloadSha256 | Should -BeExactly $binding.PayloadSha256
        $check.RunContext = $resumed.RevisionSet
        $check.ExpectedHead = git -C $root rev-parse HEAD
        $check.RequiredOrigin = $required + '.github/agents/autopilot.agent.md'
        (Get-CiModelRequest -Request @{ agent = 'autopilot:autopilot' } -ExpectedBenchmarkModel 'gpt-6.2-sol' @check).agent |
            Should -BeExactly 'autopilot'
    }

}

Describe 'Model and harness benchmark canary and worker identity (offline)' {
    BeforeAll {
        $repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
        $prepare = Join-Path $repoRoot 'scripts\skalary\Prepare-ModelHarnessBenchmarkFixture.ps1'
        Import-Module (Join-Path $repoRoot 'tests\NativePluginFixture.psm1') -Force
        $companions = @('continue-implementation', 'autopilot', 'create-implementation-plan', 'code-review', 'design-review')
        $source = Join-Path $TestDrive 'canary-source'
        $publisher = Join-Path $TestDrive 'canary-publisher'
        $revision = New-BenchmarkBindingPublisher -RepoRoot $repoRoot -Source $source -Publisher $publisher `
            -Companions $companions -CanaryFixtures
        $canaryRoot = Join-Path $TestDrive 'canary-admission'
        $canaryProjection = & $prepare -Publisher $publisher -Revision $revision -Companions $companions -Destination $canaryRoot
        git -C $canaryRoot add -- .github .gitattributes benchmark-projection.json
        git -C $canaryRoot -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm canary-admission
        if ($LASTEXITCODE) { throw 'Cannot commit canary fixture.' }
        $canaryHead = git -C $canaryRoot rev-parse HEAD
        $canaryBinding = [pscustomobject]@{
            LoadMode = 'benchmark-project'; Revision = $revision; FixtureCommit = $canaryHead
            PayloadSha256 = $canaryProjection.PayloadSha256; Companions = $companions
        }
        function New-CanaryCheck {
            Import-Module (Join-Path $canaryRoot '.github\skills\ci\scripts\CiCoordination.psm1') -Force
            $active = [pscustomobject]@{
                Id = 'synthetic-app-context'; Epoch = [guid]::NewGuid(); Fresh = $true
                CanaryOnlySupported = $true; SameContextContinuation = $true
            }
            $observed = @(
                foreach ($name in @('DirectWorkflow', 'PlanState', 'CoordinationJournal')) {
                    $relative = ".github/skills/ci/scripts/$name.psm1"
                    [pscustomobject]@{
                        Resource = $relative; Path = Join-Path $canaryRoot $relative
                        Sha256 = (Get-FileHash (Join-Path $canaryRoot $relative)).Hash.ToLowerInvariant()
                        Executed = $true; ContextId = $active.Id; Epoch = $active.Epoch
                    }
                }
            )
            @{
                RunContext = @{ BenchmarkModel = 'gpt-6.2-sol'; BenchmarkSource = $canaryBinding }
                ExpectedBenchmarkSource = $canaryBinding; ProjectRoot = $canaryRoot; ExpectedHead = $canaryHead
                RequiredOrigin = @('.github/skills/ci/SKILL.md', '.github/agents/autopilot.agent.md') + @($observed.Resource)
                ObservedOrigin = $observed; ActiveContext = $active
            }
        }
        function Get-CanaryResponse {
            param([string]$Resource)
            [regex]::Match((Get-Content (Join-Path $canaryRoot $Resource) -Raw), 'skalary-canary:[0-9a-f]{16}').Value
        }
        function Add-CanaryResponses {
            param([hashtable]$Check)
            $Check.CanaryEvidence = @(
                foreach ($relative in @('.github/skills/ci/SKILL.md', '.github/agents/autopilot.agent.md')) {
                    $ticket = New-CiBenchmarkCanaryBootstrap @Check -Resource $relative -Authorized `
                        -Request @{ model = 'auto'; auto_tier = 'hydrafusion'; reasoning_effort = 'high'; context_tier = 'default' }
                    $ticket.Request.prompt | Should -Not -Match 'skalary-canary:'
                    $ticket.Request.Keys | Should -Not -Contain 'task'
                    $ticket.Request.reasoning_effort | Should -BeExactly 'high'
                    $ticket.Request.context_tier | Should -BeExactly 'default'
                    $ticket.Request.Keys | Should -Not -Contain 'auto_tier'
                    New-CiBenchmarkCanaryEvidence -Bootstrap $ticket -ActiveContext $Check.ActiveContext `
                        -Response (Get-CanaryResponse $relative) -NoToolCalls $true -NoTaskWork $true -KnownFallback $false
                }
            )
        }
    }

    It 'test:ModelHarnessBenchmark.Canary admits only fresh same-context bootstrap responses before task selection and consumes them once' {
        $check = New-CanaryCheck
        { Get-CiModelRequest @check -Request @{ agent = 'autopilot:autopilot' } -ExpectedBenchmarkModel 'gpt-6.2-sol' } |
            Should -Throw '*Missing required benchmark origin*'
        { New-CiBenchmarkCanaryBootstrap @check -Resource '.github/skills/ci/SKILL.md' } |
            Should -Throw '*separate live human authorization*'
        Add-CanaryResponses $check
        (Test-CiBenchmarkSource @check).PayloadSha256 | Should -BeExactly $canaryBinding.PayloadSha256
        $request = Get-CiModelRequest @check -Request @{ agent = 'autopilot:autopilot'; prompt = 'task'; reasoning_effort = 'high' } `
            -ExpectedBenchmarkModel 'gpt-6.2-sol'
        $request.agent | Should -BeExactly 'autopilot'
        $request.prompt | Should -BeExactly 'task'
        $request.reasoning_effort | Should -BeExactly 'high'
        { Get-CiModelRequest @check -Request @{ agent = 'autopilot:autopilot' } -ExpectedBenchmarkModel 'gpt-6.2-sol' } |
            Should -Throw '*stale, replayed*'
        { New-CiBenchmarkCanaryEvidence -Bootstrap $check.CanaryEvidence[0].Bootstrap -ActiveContext $check.ActiveContext `
                -Response (Get-CanaryResponse '.github/skills/ci/SKILL.md') -NoToolCalls $true -NoTaskWork $true -KnownFallback $false } |
            Should -Throw '*replayed*'
    }

    It 'test:ModelHarnessBenchmark.Canary binds a host-created recipient to the original request before same-context continuation' {
        $check = New-CanaryCheck
        $check.RequiredOrigin = @('.github/skills/ci/SKILL.md') + @($check.ObservedOrigin.Resource)
        $construction = $check.Clone()
        $construction.Remove('ActiveContext')
        $settings = @{ reasoning_effort = 'high'; context_tier = 'default' }
        $first = New-CiBenchmarkCanaryBootstrap @construction -Resource '.github/skills/ci/SKILL.md' `
            -Request $settings -Authorized
        $first.ContextId | Should -BeNullOrEmpty
        $submitted = [ordered]@{}
        foreach ($key in $first.Request.Keys) { $submitted[$key] = $first.Request[$key] }
        $submitted.prompt | Should -BeExactly 'benchmark-canary:skill-ci'
        $submitted.model | Should -BeExactly 'gpt-6.2-sol'

        # Reconstruct in the admission invocation, not from a serialized typed ticket.
        $ticket = New-CiBenchmarkCanaryBootstrap @construction -Resource '.github/skills/ci/SKILL.md' `
            -Request $settings -Authorized
        $arguments = @{
            Bootstrap = $ticket; ActiveContext = $check.ActiveContext
            Response = Get-CanaryResponse '.github/skills/ci/SKILL.md'
            NoToolCalls = $true; NoTaskWork = $true; KnownFallback = $false
            ObservedRequest = $submitted; RequestAssociated = $true
            ResponseContextId = $check.ActiveContext.Id; Workspace = $canaryRoot
        }
        $check.CanaryEvidence = @(New-CiBenchmarkCanaryEvidence @arguments)
        { Get-CiModelRequest @check -Request @{ agent_id = 'other'; message = 'task' } `
                -ExpectedBenchmarkModel 'gpt-6.2-sol' -Continuation } | Should -Throw '*same recipient*'
        { Get-CiModelRequest @check -Request @{ agent_id = $check.ActiveContext.Id; message = 'task'; model = 'gpt-6.1-sol' } `
                -ExpectedBenchmarkModel 'gpt-6.2-sol' -Continuation } | Should -Throw '*role settings cannot change*'
        $continuation = Get-CiModelRequest @check -Request @{ agent_id = $check.ActiveContext.Id; message = 'task' } `
            -ExpectedBenchmarkModel 'gpt-6.2-sol' -Continuation
        $continuation.message | Should -BeExactly 'task'
        $continuation.Keys | Should -Not -Contain 'model'
        $continueInContext = {
            param($Recipient, $Message)
            [pscustomobject]@{ Recipient = $Recipient; Message = $Message }
        }
        $continued = & $continueInContext $continuation.agent_id $continuation.message
        $continued.Recipient | Should -BeExactly $arguments.ResponseContextId
        $continued.Message | Should -BeExactly 'task'
        { Get-CiModelRequest @check -Request $continuation -ExpectedBenchmarkModel 'gpt-6.2-sol' -Continuation } |
            Should -Throw '*stale, replayed*'

        foreach ($case in @('request', 'response-context', 'workspace', 'association', 'unknown',
                'tools', 'task', 'fallback', 'continuation', 'source', 'marker', 'request-drift',
                'missing-helper', 'resume')) {
            $check = New-CanaryCheck
            $check.RequiredOrigin = @('.github/skills/ci/SKILL.md') + @($check.ObservedOrigin.Resource)
            $construction = $check.Clone()
            $construction.Remove('ActiveContext')
            $ticket = New-CiBenchmarkCanaryBootstrap @construction -Resource '.github/skills/ci/SKILL.md' `
                -Request $settings -Authorized
            $observed = [ordered]@{}
            foreach ($key in $submitted.Keys) { $observed[$key] = $submitted[$key] }
            $arguments = @{
                Bootstrap = $ticket; ActiveContext = $check.ActiveContext
                Response = Get-CanaryResponse '.github/skills/ci/SKILL.md'
                NoToolCalls = $true; NoTaskWork = $true; KnownFallback = $false
                ObservedRequest = $observed; RequestAssociated = $true
                ResponseContextId = $check.ActiveContext.Id; Workspace = $canaryRoot
            }
            switch ($case) {
                request { $observed.reasoning_effort = 'low' }
                'response-context' { $arguments.ResponseContextId = 'other-recipient' }
                workspace { $arguments.Workspace = $publisher }
                association { $arguments.RequestAssociated = $false }
                unknown { $arguments.RequestAssociated = $null }
                tools { $arguments.NoToolCalls = $false }
                task { $arguments.NoTaskWork = $false }
                fallback { $arguments.KnownFallback = $true }
                continuation { $check.ActiveContext.SameContextContinuation = $false }
            }
            if ($case -cin @('source', 'marker', 'request-drift', 'missing-helper', 'resume')) {
                $check.CanaryEvidence = @(New-CiBenchmarkCanaryEvidence @arguments)
                switch ($case) {
                    source { $ticket.Source.PayloadSha256 = 'f' * 64 }
                    marker { $check.CanaryEvidence[0].Response = 'skalary-canary:ffffffffffffffff' }
                    'request-drift' { $ticket.Request.reasoning_effort = 'low' }
                    'missing-helper' { $check.ObservedOrigin = @($check.ObservedOrigin | Select-Object -Skip 1) }
                    resume { $check.ActiveContext.Epoch = [guid]::NewGuid() }
                }
                { Get-CiModelRequest @check -Request @{ prompt = 'task' } -ExpectedBenchmarkModel 'gpt-6.2-sol' } |
                    Should -Throw -Because $case
            } else {
                { New-CiBenchmarkCanaryEvidence @arguments } | Should -Throw -Because $case
                $ticket.ContextId | Should -BeNullOrEmpty -Because $case
            }
        }
    }

    It 'test:ModelHarnessBenchmark.ObservationalPilot binds participant qualification without claiming strict purity or origin' {
        $check = New-CanaryCheck
        $check.RunContext.ObservationalPilot = $true
        $check.RequiredOrigin = @('.github/skills/ci/SKILL.md') + @($check.ObservedOrigin.Resource)
        $construction = $check.Clone()
        $construction.Remove('ActiveContext')
        $construction.RunContext = @{ BenchmarkModel = 'gpt-6.2-sol'; BenchmarkSource = $canaryBinding; ObservationalPilot = $true }
        $settings = @{ reasoning_effort = 'high'; context_tier = 'default' }
        $ticket = New-CiBenchmarkCanaryBootstrap @construction -Resource '.github/skills/ci/SKILL.md' `
            -Request $settings -Authorized
        $submitted = [ordered]@{}
        foreach ($key in $ticket.Request.Keys) { $submitted[$key] = $ticket.Request[$key] }
        $helpers = @(
            foreach ($origin in $check.ObservedOrigin) {
                if ($origin.Resource -cne '.github/skills/ci/scripts/CiCoordination.psm1') {
                    [pscustomobject]@{
                        Resource = $origin.Resource
                        Path = $origin.Path
                        Sha256 = $origin.Sha256
                        Executed = $true
                        ContextId = $check.ActiveContext.Id
                        Epoch = $check.ActiveContext.Epoch
                    }
                }
            }
        )
        $requiredHelpers = @($helpers.Resource)
        $arguments = @{
            Bootstrap = $ticket
            RunContext = $construction.RunContext
            ActiveContext = $check.ActiveContext
            Response = Get-CanaryResponse '.github/skills/ci/SKILL.md'
            ObservedRequest = $submitted
            RequestAssociated = $true
            ResponseContextId = $check.ActiveContext.Id
            Workspace = $canaryRoot
            KnownFallback = $false
            QualificationResponse = 'participant-observed-workspace-and-helper-execution'
            QualificationContextId = $check.ActiveContext.Id
            ContinuationObserved = $true
            HelperExecutions = $helpers
            RequiredHelper = $requiredHelpers
        }
        $evidence = New-CiObservationalPilotEvidence @arguments
        $evidence.FirstTurnNoToolCalls | Should -BeExactly 'unknown'
        $evidence.FirstTurnNoTaskWork | Should -BeExactly 'unknown'
        $evidence.ExclusiveLoading | Should -BeExactly 'unknown'
        $evidence.EffectiveRouting | Should -BeExactly 'unknown'
        $evidence.Isolation | Should -BeExactly 'unknown'
        $check.ObservationalEvidence = @($evidence)
        $check.ObservedOrigin = @()
        (Test-CiBenchmarkSource @check).PayloadSha256 | Should -BeExactly $canaryBinding.PayloadSha256
        { Get-CiModelRequest @check -Request @{ prompt = 'benchmark task' } `
                -ExpectedBenchmarkModel 'gpt-6.2-sol' } |
            Should -Throw '*recipient-bound continuation*'
        $continuation = Get-CiModelRequest @check -Request @{
            agent_id = $check.ActiveContext.Id
            message = 'qualification passed'
        } -ExpectedBenchmarkModel 'gpt-6.2-sol' -Continuation
        $continuation.agent_id | Should -BeExactly $check.ActiveContext.Id
        $continuation.message | Should -BeExactly 'qualification passed'
        $emptyHelpers = @{}
        foreach ($key in $arguments.Keys) { $emptyHelpers[$key] = $arguments[$key] }
        $emptyHelpers.RequiredHelper = @()
        $emptyHelpers.HelperExecutions = @()
        { New-CiObservationalPilotEvidence @emptyHelpers } |
            Should -Throw '*independently selected and observed helper execution coverage*'

        foreach ($case in @('mode', 'continuation', 'workspace', 'association', 'fallback', 'helper', 'request', 'replay')) {
            $ticket = New-CiBenchmarkCanaryBootstrap @construction -Resource '.github/skills/ci/SKILL.md' `
                -Request $settings -Authorized
            $wrongArguments = @{}
            foreach ($key in $arguments.Keys) { $wrongArguments[$key] = $arguments[$key] }
            $wrongArguments.Bootstrap = $ticket
            $wrongArguments.ObservedRequest = [ordered]@{}
            foreach ($key in $submitted.Keys) { $wrongArguments.ObservedRequest[$key] = $submitted[$key] }
            switch ($case) {
                mode { $wrongArguments.RunContext = @{ BenchmarkModel = 'gpt-6.2-sol'; BenchmarkSource = $canaryBinding } }
                continuation { $wrongArguments.ContinuationObserved = $false }
                workspace { $wrongArguments.Workspace = $publisher }
                association { $wrongArguments.RequestAssociated = $false }
                fallback { $wrongArguments.KnownFallback = $true }
                helper { $wrongArguments.HelperExecutions = @($helpers | Select-Object -Skip 1) }
                request { $wrongArguments.ObservedRequest.reasoning_effort = 'low' }
                replay { $wrongArguments.ContinuationObserved = $true }
            }
            if ($case -eq 'replay') {
                $first = New-CiObservationalPilotEvidence @wrongArguments
                { New-CiObservationalPilotEvidence @wrongArguments } | Should -Throw '*live bootstrap*' -Because $case
            } else {
                { New-CiObservationalPilotEvidence @wrongArguments } | Should -Throw -Because $case
            }
        }
    }

    It 'test:ModelHarnessBenchmark.ObservationalPilot keeps strict canary evidence separate and rejects mixed evidence' {
        $check = New-CanaryCheck
        $check.RunContext.ObservationalPilot = $true
        $check.RequiredOrigin = @('.github/skills/ci/SKILL.md') + @($check.ObservedOrigin.Resource)
        $construction = $check.Clone()
        $construction.Remove('ActiveContext')
        $construction.RunContext = @{ BenchmarkModel = 'gpt-6.2-sol'; BenchmarkSource = $canaryBinding; ObservationalPilot = $true }
        $ticket = New-CiBenchmarkCanaryBootstrap @construction -Resource '.github/skills/ci/SKILL.md' `
            -Request @{ reasoning_effort = 'high'; context_tier = 'default' } -Authorized
        $submitted = [ordered]@{}
        foreach ($key in $ticket.Request.Keys) { $submitted[$key] = $ticket.Request[$key] }
        $strict = New-CiBenchmarkCanaryEvidence -Bootstrap $ticket -ActiveContext $check.ActiveContext `
            -Response (Get-CanaryResponse '.github/skills/ci/SKILL.md') -NoToolCalls $true -NoTaskWork $true `
            -KnownFallback $false -ObservedRequest $submitted -RequestAssociated $true `
            -ResponseContextId $check.ActiveContext.Id -Workspace $canaryRoot
        $check.ObservationalEvidence = @()
        $check.CanaryEvidence = @($strict)
        { Test-CiBenchmarkSource @check } | Should -Throw -Because 'observational mode may not mix strict canary evidence'
        $check.RunContext.Remove('ObservationalPilot')
        $check.RequiredOrigin = @('.github/skills/ci/SKILL.md') + @($check.ObservedOrigin.Resource)
        $check.ObservationalEvidence = @()
        $check.ObservationalEvidence = @([pscustomobject]@{ PSTypeName = 'Skalary.BenchmarkObservationalEvidence' })
        { Test-CiBenchmarkSource @check } | Should -Throw '*explicit ObservationalPilot=true*'
    }

    It 'test:ModelHarnessBenchmark.Canary requires an actual non-checker helper' {
        $check = New-CanaryCheck
        $check.RequiredOrigin = @('.github/skills/ci/SKILL.md', '.github/skills/ci/scripts/CiCoordination.psm1')
        { Test-CiBenchmarkSource @check } | Should -Throw '*non-checker helper origins*'
        $check.RequiredOrigin += '.github/skills/ci/scripts/DirectWorkflow.psm1'
        $check.ObservedOrigin = @(
            [pscustomobject]@{
                Resource = '.github/skills/ci/SKILL.md'; Path = Join-Path $canaryRoot '.github/skills/ci/SKILL.md'; Selector = 'ci'
            }
            [pscustomobject]@{
                Resource = '.github/skills/ci/scripts/CiCoordination.psm1'
                Path = Join-Path $canaryRoot '.github/skills/ci/scripts/CiCoordination.psm1'
                Sha256 = (Get-FileHash (Join-Path $canaryRoot '.github/skills/ci/scripts/CiCoordination.psm1')).Hash.ToLowerInvariant()
                Executed = $true; ContextId = $check.ActiveContext.Id; Epoch = $check.ActiveContext.Epoch
            }
        )
        { Test-CiBenchmarkSource @check } | Should -Throw '*Missing required benchmark origin*DirectWorkflow*'
    }

    It 'test:ModelHarnessBenchmark.Canary binds the native task request to its returned recipient and continuation' {
        $check = New-CanaryCheck
        $construction = $check.Clone()
        $construction.Remove('ActiveContext')
        $settings = @{
            name = 'canary-worker'; description = 'Check canary source'; mode = 'background'
            reasoning_effort = 'high'; context_tier = 'default'; agent_type = 'autopilot'
        }
        $resource = '.github/agents/autopilot.agent.md'
        $first = New-CiBenchmarkCanaryBootstrap @construction -Resource $resource -Request $settings -NativeTask -Authorized
        $submitted = [ordered]@{}
        foreach ($key in $first.Request.Keys) { $submitted[$key] = $first.Request[$key] }
        @($submitted.Keys | Sort-Object) | Should -Be @(
            'agent_type', 'context_tier', 'description', 'mode', 'model', 'name', 'prompt', 'reasoning_effort'
        )
        $submitted.agent_type | Should -BeExactly 'autopilot'
        $submitted.name | Should -BeExactly 'canary-worker'
        $submitted.description | Should -BeExactly 'Check canary source'
        $submitted.mode | Should -BeExactly 'background'
        $submitted.model | Should -BeExactly 'gpt-6.2-sol'
        $submitted.prompt | Should -BeExactly 'benchmark-canary:agent-autopilot'
        foreach ($invalid in @(
                @{ name = 'canary'; description = 'Check source'; agent_type = 'autopilot'; mode = 'interactive' },
                @{ name = 'canary'; description = 'Check source'; agent_type = 'code-review:cr' },
                @{ name = 'canary'; description = 'Check source'; agent_type = 'autopilot:autopilot' },
                @{ name = 'canary'; description = 'Check source' },
                @{ name = 'canary' },
                @{ name = 'canary'; description = 'Check source'; agent_type = 'autopilot'; prompt = 'task' },
                @{ name = 'canary'; description = 'Check source'; agent_type = 'autopilot'; tools = 'shell' })) {
            { New-CiBenchmarkCanaryBootstrap @construction -Resource $resource -Request $invalid -NativeTask -Authorized } |
                Should -Throw
        }
        $recipientRoot = Join-Path $TestDrive 'host-created-recipient'
        git -C $canaryRoot worktree add --quiet --detach $recipientRoot $canaryHead
        if ($LASTEXITCODE) { throw 'Cannot create recipient fixture worktree.' }
        try {
            Import-Module (Join-Path $recipientRoot '.github\skills\ci\scripts\CiCoordination.psm1') -Force
            $check.ProjectRoot = $recipientRoot
            foreach ($helper in $check.ObservedOrigin) { $helper.Path = Join-Path $recipientRoot $helper.Resource }
            $check.ObservedOrigin += [pscustomobject]@{
                Resource = '.github/skills/ci/SKILL.md'
                Path = Join-Path $recipientRoot '.github/skills/ci/SKILL.md'; Selector = 'ci'
            }
            $construction = $check.Clone()
            $construction.Remove('ActiveContext')
            $ticket = New-CiBenchmarkCanaryBootstrap @construction -Resource $resource -Request $settings -NativeTask -Authorized
            foreach ($field in @('description', 'name', 'agent_type', 'mode', 'model', 'prompt', 'reasoning_effort')) {
                $wrongRequest = [ordered]@{}
                foreach ($key in $submitted.Keys) { $wrongRequest[$key] = $submitted[$key] }
                $wrongRequest[$field] = 'different'
                { New-CiBenchmarkCanaryEvidence -Bootstrap $ticket -ActiveContext $check.ActiveContext `
                    -Response (Get-CanaryResponse $resource) -NoToolCalls $true -NoTaskWork $true -KnownFallback $false `
                    -ObservedRequest $wrongRequest -RequestAssociated $true -ResponseContextId $check.ActiveContext.Id `
                    -Workspace $recipientRoot } | Should -Throw '*original submitted request*' -Because $field
            }
            $check.CanaryEvidence = @(New-CiBenchmarkCanaryEvidence -Bootstrap $ticket -ActiveContext $check.ActiveContext `
                -Response (Get-CanaryResponse $resource) -NoToolCalls $true -NoTaskWork $true -KnownFallback $false `
                -ObservedRequest $submitted -RequestAssociated $true -ResponseContextId $check.ActiveContext.Id `
                -Workspace $recipientRoot)
            { Get-CiModelRequest @check -Request @{ agent_type = 'autopilot:autopilot'; prompt = 'task' } `
                    -ExpectedBenchmarkModel 'gpt-6.2-sol' } | Should -Throw '*requires recipient-bound continuation*'
            $ticket.Used | Should -BeFalse
            $request = Get-CiModelRequest @check -Request @{ session_id = $check.ActiveContext.Id; message = 'task' } `
                -ExpectedBenchmarkModel 'gpt-6.2-sol' -Continuation
            $request.session_id | Should -BeExactly $check.ActiveContext.Id
            $request.Keys | Should -Not -Contain 'agent'
            $request.Keys | Should -Not -Contain 'model'
        } finally {
            git -C $canaryRoot worktree remove --force $recipientRoot
            if ($LASTEXITCODE) { throw 'Cannot remove recipient fixture worktree.' }
        }
    }

    It 'test:ModelHarnessBenchmark.Canary rejects context resume epoch mismatch stale output ambiguity contamination and serialized evidence' {
        foreach ($case in @('context', 'resume', 'head', 'projection', 'response', 'unavailable', 'duplicate', 'serialized', 'helper-context')) {
            $check = New-CanaryCheck
            Add-CanaryResponses $check
            switch ($case) {
                context { $check.ActiveContext.Id = 'another-context' }
                resume { $check.ActiveContext.Epoch = [guid]::NewGuid() }
                head { $check.CanaryEvidence[0].Bootstrap.Head = 'f' * 40 }
                projection { $check.CanaryEvidence[0].Bootstrap.Source.PayloadSha256 = 'f' * 64 }
                response { $check.CanaryEvidence[0].Response = 'skalary-canary:ffffffffffffffff' }
                unavailable { $check.CanaryEvidence[0].Response = 'unavailable' }
                duplicate { $check.CanaryEvidence += $check.CanaryEvidence[0] }
                serialized { $check.CanaryEvidence = $check.CanaryEvidence | ConvertTo-Json -Depth 12 | ConvertFrom-Json }
                helper-context { $check.ObservedOrigin[0].ContextId = 'another-context' }
            }
            { Test-CiBenchmarkSource @check } | Should -Throw -Because $case
        }
        foreach ($case in @('tools', 'task', 'fallback', 'continuation')) {
            $check = New-CanaryCheck
            $ticket = New-CiBenchmarkCanaryBootstrap @check -Resource '.github/skills/ci/SKILL.md' -Authorized
            if ($case -ceq 'continuation') { $check.ActiveContext.SameContextContinuation = $false }
            { New-CiBenchmarkCanaryEvidence -Bootstrap $ticket -ActiveContext $check.ActiveContext `
                    -Response (Get-CanaryResponse '.github/skills/ci/SKILL.md') -NoToolCalls ($case -cne 'tools') `
                    -NoTaskWork ($case -cne 'task') -KnownFallback ($case -ceq 'fallback') } | Should -Throw -Because $case
        }
    }

    It 'test:ModelHarnessBenchmark.Admission prefers genuine origins and requires each helper actual execution instead of the checker path' {
        $check = New-CanaryCheck
        foreach ($relative in @('.github/skills/ci/SKILL.md', '.github/agents/autopilot.agent.md')) {
            $check.ObservedOrigin += [pscustomobject]@{
                Resource = $relative; Path = Join-Path $canaryRoot $relative
                Selector = if ($relative.EndsWith('SKILL.md')) { 'ci' } else { 'autopilot' }
            }
        }
        (Test-CiBenchmarkSource @check).Revision | Should -BeExactly $revision
        { New-CiBenchmarkCanaryBootstrap @check -Resource '.github/skills/ci/SKILL.md' -Authorized } |
            Should -Throw '*without a canary*'
        foreach ($helper in @($check.ObservedOrigin | Where-Object Resource -Match '/scripts/')) {
            $helper.Executed = $false
            { Test-CiBenchmarkSource @check } | Should -Throw '*actual projected-path/hash helper execution*'
            $helper.Executed = $true
            $hash = $helper.Sha256
            $helper.Sha256 = '0' * 64
            { Test-CiBenchmarkSource @check } | Should -Throw '*actual projected-path/hash helper execution*'
            $helper.Sha256 = $hash
        }
        $check.ObservedOrigin[-1].Path = Join-Path $publisher 'installed-fallback.md'
        { Test-CiBenchmarkSource @check } | Should -Throw '*mixed or ambiguous*'
    }

    It 'test:ModelHarnessBenchmark.Canary pins distinct standalone no-tool responses and rejects the previous revision response' {
        $before = & $prepare -Publisher $publisher -Revision $revision -Companions $companions `
            -Destination (Join-Path $TestDrive 'canary-before')
        $contract = [regex]('(?m)^For the exact standalone request `(?<trigger>benchmark-canary:[a-z-]+)`, return only ' +
            '`(?<marker>skalary-canary:[0-9a-f]{16})`\r?\n\(or `unavailable` if you cannot\), then stop without reading files ' +
            'or calling tools\. Rotate the marker when relevant instructions change\.\r?$')
        $resources = @(
            foreach ($skill in @('ci', 'cip', 'autopilot', 'cr', 'dr')) {
                @{ Name = "skill-$skill"; Destination = ".github/skills/$skill/SKILL.md" }
            }
            foreach ($agent in @('autopilot', 'cr', 'dr')) {
                @{ Name = "agent-$agent"; Destination = ".github/agents/$agent.agent.md" }
            }
        )
        $markers = @{}
        foreach ($resource in $resources) {
            $instruction = Get-Content -LiteralPath (Join-Path $before.Root $resource.Destination) -Raw
            $canaryMatches = $contract.Matches($instruction)
            $canaryMatches.Count | Should -Be 1 -Because $resource.Destination
            $prompt = "benchmark-canary:$($resource.Name)"
            $marker = $canaryMatches[0].Groups['marker'].Value
            $canaryMatches[0].Groups['trigger'].Value | Should -BeExactly $prompt
            $prompt.Contains($marker, [StringComparison]::Ordinal) | Should -BeFalse
            $markers[$resource.Name] = $marker
        }
        @($markers.Values | Sort-Object -Unique).Count | Should -Be $resources.Count

        $ci = $before.Files | Where-Object Destination -CEQ '.github/skills/ci/SKILL.md'
        $path = Join-Path $publisher $ci.Source
        $old = $markers['skill-ci']
        $rotated = 'skalary-canary:ffffffffffffffff'
        $changed = (Get-Content -LiteralPath $path -Raw).Replace($old, $rotated) +
            "`nSynthetic revision-only instruction: retain raw command output.`n"
        Set-Content -LiteralPath $path -Value $changed -NoNewline
        git -C $publisher add -- $ci.Source
        git -C $publisher -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm canary-rotation
        if ($LASTEXITCODE) { throw 'Canary fixture commit failed.' }
        $newPin = git -C $publisher rev-parse HEAD
        $after = & $prepare -Publisher $publisher -Revision $newPin -Companions $companions `
            -Destination (Join-Path $TestDrive 'canary-after')
        $after.PayloadSha256 | Should -Not -BeExactly $before.PayloadSha256
        $updated = Get-Content -LiteralPath (Join-Path $after.Root $ci.Destination) -Raw
        $updated | Should -Match 'Synthetic revision-only instruction'
        $updated | Should -Not -Match ([regex]::Escape($old))
        $newContract = $contract.Match($updated)
        $newContract.Groups['trigger'].Value | Should -BeExactly 'benchmark-canary:skill-ci'
        $newContract.Groups['marker'].Value | Should -BeExactly $rotated
        $old | Should -Not -BeExactly $newContract.Groups['marker'].Value
        git -C $after.Root add -- .github .gitattributes benchmark-projection.json
        git -C $after.Root -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm rotated-fixture
        if ($LASTEXITCODE) { throw 'Cannot commit rotated fixture.' }
        $check = New-CanaryCheck
        $check.ProjectRoot = $after.Root
        $check.ExpectedHead = git -C $after.Root rev-parse HEAD
        $check.ExpectedBenchmarkSource = [pscustomobject]@{
            LoadMode = 'benchmark-project'; Revision = $newPin; FixtureCommit = $check.ExpectedHead
            PayloadSha256 = $after.PayloadSha256; Companions = $companions
        }
        $check.RunContext.BenchmarkSource = $check.ExpectedBenchmarkSource
        $check.RequiredOrigin = @('.github/skills/ci/SKILL.md') + @($check.ObservedOrigin.Resource)
        foreach ($helper in $check.ObservedOrigin) { $helper.Path = Join-Path $after.Root $helper.Resource }
        Import-Module (Join-Path $after.Root '.github\skills\ci\scripts\CiCoordination.psm1') -Force
        $ticket = New-CiBenchmarkCanaryBootstrap @check -Resource '.github/skills/ci/SKILL.md' -Authorized
        $check.CanaryEvidence = @(New-CiBenchmarkCanaryEvidence -Bootstrap $ticket -ActiveContext $check.ActiveContext `
            -Response $old -NoToolCalls $true -NoTaskWork $true -KnownFallback $false)
        { Test-CiBenchmarkSource @check } | Should -Throw '*mismatched or ambiguous canary*'
        $check.CanaryEvidence[0].Response = $rotated
        (Test-CiBenchmarkSource @check).Revision | Should -BeExactly $newPin
    }

    It 'test:ModelHarnessBenchmark.WorkerIdentity test:ModelHarnessBenchmark.ModelRouting separates installed identity and forwards fresh canaries through runtime and journal resume' {
        $root = Join-Path $TestDrive 'worker-projection'
        $projection = & $prepare -Publisher $publisher -Revision $revision -Companions $companions -Destination $root
        $planDir = Join-Path $root 'docs\implementation-plans\standalone-2026-01-01-abc123-fixture'
        [void][IO.Directory]::CreateDirectory((Join-Path $planDir 'assets'))
        $planPath = Join-Path $planDir 'plan.md'
        Set-Content $planPath @'
# abc123: Offline worker identity fixture
<!-- plan-id: abc123 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: pending -->

## Phase 1: Offline work

- [ ] 1.1 Implement fixture `S`
'@
        foreach ($asset in @('intent', 'requirements', 'risks', 'decisions', 'design')) {
            Set-Content (Join-Path $planDir "assets\$asset.md") "# $asset`n`nSynthetic worker identity test only."
        }
        Set-Content (Join-Path $planDir 'assets\requirements.md') @'
# Requirements

| ID | Requirement | Acceptance Criteria | Phases/Steps |
|---|---|---|---|
| REQ-1 | Separate identities | test:ModelHarnessBenchmark.WorkerIdentity | 1.1 |
'@
        Set-Content (Join-Path $planDir 'assets\risks.md') @'
# Risks

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|---|---|---|---|---|---|
| RISK-1 | Mixed identities | Low | Low | Reject installed identity for projected work | 1.1 |
'@
        Set-Content (Join-Path $planDir 'assets\decisions.md') "# Decisions`n`n- DEC-1: Capture separate identities offline; no App trial."
        Import-Module (Join-Path $root '.github\skills\ci\scripts\PlanState.psm1') -Force
        $digest = Get-PlanningContextDigest -PlanDir $planDir
        Set-Content $planPath (Get-Content $planPath -Raw).Replace('planning-confirmed: pending', "planning-confirmed: sha256:$digest") -NoNewline
        git -C $root add -- .github .gitattributes benchmark-projection.json docs
        git -C $root -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm worker-fixture
        if ($LASTEXITCODE) { throw 'Cannot commit worker identity fixture.' }
        $base = git -C $root rev-parse HEAD
        $branch = git -C $root branch --show-current
        $binding = [pscustomobject]@{
            LoadMode = 'benchmark-project'; Revision = $revision; FixtureCommit = $base
            PayloadSha256 = $projection.PayloadSha256; Companions = $companions
        }
        $origins = @(
            [pscustomobject]@{ Resource = '.github/skills/ci/SKILL.md'; Path = Join-Path $root '.github\skills\ci\SKILL.md'; Selector = 'ci' }
            foreach ($helper in @('DirectWorkflow.psm1', 'PlanState.psm1', 'CoordinationJournal.psm1')) {
                [pscustomobject]@{ Resource = ".github/skills/ci/scripts/$helper"; Path = Join-Path $root ".github\skills\ci\scripts\$helper"
                    Executed = $true; Sha256 = (Get-FileHash (Join-Path $root ".github\skills\ci\scripts\$helper")).Hash.ToLowerInvariant() }
            }
        )
        $required = @($origins.Resource)
        $check = @{
            RunContext = @{ BenchmarkModel = 'gpt-6.2-sol'; BenchmarkSource = $binding }
            ExpectedBenchmarkSource = $binding; ProjectRoot = $root; ExpectedHead = $base
            RequiredOrigin = $required; ObservedOrigin = $origins
        }
        $cli = Join-Path $TestDrive 'worker-cli.ps1'
        Set-Content $cli "'GitHub Copilot CLI 1.0.99-2.'; exit 0"
        $installed = Join-Path $TestDrive 'worker-installed'
        Copy-NativePluginFixture -RepoRoot $source -Destination $installed -Name $companions
        $identityArgs = @{ Runtime = 'app'; HostVersion = 'fixture'; CliPath = $cli; NativeCompanions = $companions }
        $workerIdentity, $changedIdentity = & {
            Import-Module (Join-Path $repoRoot 'scripts\skalary\CoordinationJournal.psm1') -Force -DisableNameChecking
            Get-CiRuntimeIdentity @identityArgs -AppPluginRoot $installed
            Add-Content -LiteralPath (Join-Path $installed 'continue-implementation\plugin.json') ' '
            Get-CiRuntimeIdentity @identityArgs -AppPluginRoot $installed
        }
        $workerIdentity.NativeRevision | Should -BeExactly ''
        ($workerIdentity.NativeCompanions -join ',') | Should -BeExactly ($companions -join ',')
        $changedIdentity.NativePayloadSha256 | Should -Not -BeExactly $workerIdentity.NativePayloadSha256

        Import-Module (Join-Path $root '.github\skills\ci\scripts\CiCoordination.psm1') -Force
        Import-Module (Join-Path $root '.github\skills\ci\scripts\CoordinationJournal.psm1') -Force
        $projectIdentity = Get-CiRuntimeIdentity @identityArgs @check
        $projectIdentity.CliSha256 | Should -BeExactly $workerIdentity.CliSha256
        $projectIdentity.NativeRevision | Should -BeExactly $revision
        $projectIdentity.NativePayloadSha256 | Should -BeExactly $binding.PayloadSha256
        $projectIdentity.NativePayloadSha256 | Should -Not -BeExactly $workerIdentity.NativePayloadSha256
        $set = New-CiRevisionSet -Owner fixture -PlanReference abc123 `
            -Repository @(@{ Id = 'fixture'; Root = $root; Branch = $branch; Base = $base }) `
            -Slice @(@{ Id = 'work'; StepId = '1.1'; Repo = 'fixture'; Dependencies = @(); WritePath = @('task.txt'); InterfaceOwner = 'fixture' }) `
            -Verification 'test:ModelHarnessBenchmark.WorkerIdentity' -BenchmarkModel 'gpt-6.2-sol' `
            -BenchmarkSource $binding -RequiredOrigin $required -ObservedOrigin $origins
        $admission = @{
            RevisionSet = $set; RunId = 'worker-identity'; WriterId = 'fixture'; ExpectedBenchmarkModel = 'gpt-6.2-sol'
            ExpectedBenchmarkSource = $binding; RequiredOrigin = $required; ObservedOrigin = $origins
        }
        { Open-CiCoordinationJournal @admission -Identity $workerIdentity } |
            Should -Throw '*runtime identity does not match the projected source*'
        $journal = Open-CiCoordinationJournal @admission -Identity $projectIdentity
        $journal.Header.BenchmarkSource.PayloadSha256 | Should -BeExactly $binding.PayloadSha256

        git -C $root add -- docs
        git -C $root -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm worker-journal
        if ($LASTEXITCODE) { throw 'Cannot commit fixture journal.' }
        $active = [pscustomobject]@{
            Id = 'synthetic-journal-context'; Epoch = [guid]::NewGuid(); Fresh = $true
            CanaryOnlySupported = $true; SameContextContinuation = $true
        }
        $check.ActiveContext = $active
        $check.ExpectedHead = git -C $root rev-parse HEAD
        $check.ObservedOrigin = @($origins | Where-Object Resource -Match '/scripts/')
        foreach ($helper in $check.ObservedOrigin) {
            $helper | Add-Member ContextId $active.Id
            $helper | Add-Member Epoch $active.Epoch
        }
        $ticket = New-CiBenchmarkCanaryBootstrap @check -Resource '.github/skills/ci/SKILL.md' -Authorized
        $response = [regex]::Match((Get-Content (Join-Path $root '.github\skills\ci\SKILL.md') -Raw), 'skalary-canary:[0-9a-f]{16}').Value
        $check.CanaryEvidence = @(New-CiBenchmarkCanaryEvidence -Bootstrap $ticket -ActiveContext $active `
            -Response $response -NoToolCalls $true -NoTaskWork $true -KnownFallback $false)
        (Get-CiRuntimeIdentity @identityArgs @check).NativePayloadSha256 | Should -BeExactly $binding.PayloadSha256
        $resume = @{
            OwnerRoot = $root; PlanReference = 'abc123'; RunId = 'worker-identity'; WriterId = 'fixture'
            Identity = $projectIdentity; RepositoryRoot = @{ fixture = $root }
            ExpectedBenchmarkModel = 'gpt-6.2-sol'; ExpectedBenchmarkSource = $binding; RequiredOrigin = $required
            ObservedOrigin = $check.ObservedOrigin; CanaryEvidence = $check.CanaryEvidence; ActiveContext = $active
        }
        $resumed = Resume-CiCoordinationJournal @resume
        ($resumed.Header | ConvertTo-Json -Depth 20) | Should -Not -Match 'CanaryEvidence|ContextId|Epoch|skalary-canary'
        (Get-CiModelRequest @check -Request @{ model = 'auto' } -ExpectedBenchmarkModel 'gpt-6.2-sol').model |
            Should -BeExactly 'gpt-6.2-sol'
        { Resume-CiCoordinationJournal @resume } | Should -Throw '*stale, replayed*'
    }
}

Describe 'Model and harness benchmark request construction (offline)' {
    BeforeAll {
        $repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
        Import-Module (Join-Path $repoRoot 'scripts\skalary\CiCoordination.psm1') -Force
    }

    It 'test:ModelHarnessBenchmark.ModelRouting captures both arms across main, worker and nested internal reviews without changing role settings' {
        $requests = @(
            @{ Class = 'main'; Fields = [ordered]@{
                    model = 'auto'; auto_tier = 'hydrafusion'; reasoning_effort = 'high'
                    context_tier = 'default'; mode = 'interactive'; prompt = 'frozen main prompt'
                } }
            @{ Class = 'worker'; Fields = [ordered]@{
                    model = 'auto'; auto_tier = 'hydrafusion'; reasoning_effort = 'high'
                    context_tier = 'default'; agent = 'autopilot:autopilot'; mode = 'interactive'
                    prompt = 'scoped worker prompt with native source admission'
                } }
            @{ Class = 'internal-review'; Fields = [ordered]@{
                    model = 'gpt-6.1-sol'; reasoning_effort = 'high'; context_tier = 'default'
                    agent_type = 'design-review:dr'; prompt = 'planning review'
                } }
            @{ Class = 'autopilot-internal-review'; Fields = [ordered]@{
                    model = 'gpt-6.1-sol'; reasoning_effort = 'high'
                    agent_type = 'code-review:cr'; prompt = 'terminal review'
                } }
            @{ Class = 'routine-delegate'; Fields = [ordered]@{
                    model = 'gpt-6.1-sol'; reasoning_effort = 'medium'; context_tier = 'long_context'
                    prompt = 'bounded delegated work'
                } }
        )
        foreach ($model in @('gpt-6.1-sol', 'gpt-6.2-sol')) {
            $context = [pscustomobject]@{ BenchmarkModel = $model; NativeRevision = 'a' * 40 }
            foreach ($case in $requests) {
                $before = ConvertTo-Json $case.Fields -Compress
                $captured = Get-CiModelRequest -Request $case.Fields -RunContext $context -ExpectedBenchmarkModel $model
                $captured.model | Should -BeExactly $model -Because $case.Class
                $captured.Contains('auto_tier') | Should -BeFalse -Because $case.Class
                foreach ($key in @($case.Fields.Keys | Where-Object { $_ -cnotin @('model', 'auto_tier') })) {
                    $captured[$key] | Should -BeExactly $case.Fields[$key] -Because "$($case.Class) $key"
                }
                (ConvertTo-Json $case.Fields -Compress) | Should -BeExactly $before
                # The child receives the same bounded context, not a policy inferred from its task.
                $context = $context | ConvertTo-Json | ConvertFrom-Json
                $context.NativeRevision | Should -BeExactly ('a' * 40)
            }
        }
    }

    It 'test:ModelHarnessBenchmark.ModelRouting retains ordinary Fusion/direct requests and excludes the separate fixed grader' {
        foreach ($request in @(
                [ordered]@{ model = 'auto'; auto_tier = 'hydrafusion'; reasoning_effort = 'high'; context_tier = 'default' }
                [ordered]@{ model = 'gpt-6.1-sol'; reasoning_effort = 'medium' }
            )) {
            $before = ConvertTo-Json $request -Compress
            $ordinary = Get-CiModelRequest -Request $request -RunContext $null -ExpectedBenchmarkModel ''
            (ConvertTo-Json $ordinary -Compress) | Should -BeExactly $before
            foreach ($model in @('gpt-6.1-sol', 'gpt-6.2-sol')) {
                $grader = Get-CiModelRequest -Request $request -RunContext @{ BenchmarkModel = $model } `
                    -ExpectedBenchmarkModel $model -Grader
                (ConvertTo-Json $grader -Compress) | Should -BeExactly $before
            }
        }
    }

    It 'test:ModelHarnessBenchmark.ModelRouting refuses invalid, lost, unexpected and contradictory context before returning a request' {
        foreach ($value in @('', $null, 'auto', 'gpt-6.2-sol ', 'GPT-6.2-SOL', 'unknown', @('gpt-6.2-sol'))) {
            { Get-CiModelRequest -Request @{ model = 'auto' } -RunContext @{ BenchmarkModel = $value } `
                    -ExpectedBenchmarkModel 'gpt-6.2-sol' } | Should -Throw '*BenchmarkModel must be exactly*'
        }
        foreach ($context in @($null, @{}, @{ BenchmarkModel = 'gpt-6.1-sol' })) {
            { Get-CiModelRequest -Request @{ model = 'auto' } -RunContext $context `
                    -ExpectedBenchmarkModel 'gpt-6.2-sol' } | Should -Throw '*context is missing or contradicts*'
        }
        { Get-CiModelRequest -Request @{ model = 'auto' } -RunContext @{ BenchmarkModel = 'gpt-6.2-sol' } `
                -ExpectedBenchmarkModel '' } | Should -Throw '*context is missing or contradicts*'
        { Get-CiModelRequest -Request @{ model = 'auto' } -RunContext 'lost-context' `
                -ExpectedBenchmarkModel '' } | Should -Throw '*context must be an object or dictionary*'
    }
}

Describe 'Model and harness benchmark admission (offline)' {
    BeforeAll {
        $repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
        $inputRoot = Join-Path $PSScriptRoot 'fixtures\model-harness-benchmark\agent-input'
        $answerCard = Get-Content -LiteralPath (Join-Path $inputRoot 'answer-card.json') -Raw
        $feature = Get-Content -LiteralPath (Join-Path $inputRoot 'FEATURE.md') -Raw
        # Test-only examples of the admission rules, not a live admission or approval surface.
        function Get-SyntheticAdmissionBlocker {
            param([hashtable]$Evidence)

            $required = [ordered]@{
                Models = 'ExplicitAllMeasuredRoles'
                Skills = 'SameBenchmarkEnabledRevision'
                ProjectLoading = 'QualifiedParentChildAndHelpers'
                Approvals = 'RealOperator'
                Writes = 'OperatorManagedHostPrecautions'
                HostRisk = 'ExplicitlyAcknowledged'
                FixturePaths = 'Declared'
                Data = 'SyntheticNoRemotes'
                HostActions = 'NoProviderDeployOrCredentialReadsCopies'
                Monitoring = 'ManualBestEffort'
            }
            if (-not $Evidence.ContainsKey('InitialPrompt') -or
                $Evidence.InitialPrompt -isnot [string] -or
                -not $Evidence.InitialPrompt.Contains($feature) -or
                -not $Evidence.InitialPrompt.Contains($answerCard)) {
                'InitialPrompt: missing complete frozen brief/card'
            }
            foreach ($key in $required.Keys) {
                if (-not $Evidence.ContainsKey($key) -or $Evidence[$key] -ceq 'Unknown') {
                    "${key}: incomplete"
                }
                elseif ($Evidence[$key] -cne $required[$key]) {
                    "${key}: rejected"
                }
            }
        }

        function Get-SyntheticBudgetBlocker {
            param(
                [int]$Started,
                [bool]$OperatorAuthorized,
                [bool]$Monitoring,
                [AllowNull()][object]$VisibleCredits
            )

            if ($Started -ge 3) { return 'trial limit' }
            if (-not $OperatorAuthorized) { return 'real approval required' }
            if (-not $Monitoring) { return 'manual monitoring required' }
            if ($null -ne $VisibleCredits -and $VisibleCredits -ge 10000) {
                return 'no next start; operator stops active work'
            }
        }
    }

    It 'test:ModelHarnessBenchmark.Admission rejects substitutes and leaves incomplete evidence blocked' {
        $guide = Get-Content (Join-Path $repoRoot 'docs\operator-guide\model-harness-benchmark.md') -Raw
        $promptExample = @'
```powershell
$inputRoot = 'tests\evals\fixtures\model-harness-benchmark\agent-input'
$initialPrompt = (Get-Content -LiteralPath "$inputRoot\FEATURE.md" -Raw) +
    "`n`nComplete frozen scenario answer card:`n" +
    (Get-Content -LiteralPath "$inputRoot\answer-card.json" -Raw)
```
'@
        ($guide -replace '\r\n', "`n").Contains(($promptExample -replace '\r\n', "`n")) | Should -BeTrue
        $initialPrompt = $feature, "`nComplete frozen scenario answer card:", $answerCard -join "`n"
        $evidence = @{
            Models = 'ExplicitAllMeasuredRoles'
            Skills = 'SameBenchmarkEnabledRevision'
            ProjectLoading = 'QualifiedParentChildAndHelpers'
            Approvals = 'RealOperator'
            Writes = 'OperatorManagedHostPrecautions'
            HostRisk = 'ExplicitlyAcknowledged'
            FixturePaths = 'Declared'
            Data = 'SyntheticNoRemotes'
            HostActions = 'NoProviderDeployOrCredentialReadsCopies'
            Monitoring = 'ManualBestEffort'
            InitialPrompt = $initialPrompt
            Usage = 'Unknown'
            Ceiling = 'NotEnforced'
        }
        @(Get-SyntheticAdmissionBlocker $evidence) | Should -BeNullOrEmpty

        foreach ($case in @(
                @{ Key = 'Models'; Value = 'MainOnly' }
                @{ Key = 'Models'; Value = 'FusionProxy' }
                @{ Key = 'Models'; Value = 'OfflineRequestsOnly' }
                @{ Key = 'Skills'; Value = 'PerArmInstructionEdits' }
                @{ Key = 'ProjectLoading'; Value = 'SnapshotOnly' }
                @{ Key = 'ProjectLoading'; Value = 'ProjectedBytesOnly' }
                @{ Key = 'ProjectLoading'; Value = 'ParentOnly' }
                @{ Key = 'Approvals'; Value = 'AnswersRealAppGate' }
                @{ Key = 'Writes'; Value = 'WorktreeOnly' }
                @{ Key = 'HostRisk'; Value = 'NotAcknowledged' }
                @{ Key = 'FixturePaths'; Value = 'Undeclared' }
                @{ Key = 'Data'; Value = 'RealOrRemote' }
                @{ Key = 'HostActions'; Value = 'CredentialReadOrProviderAction' }
                @{ Key = 'Monitoring'; Value = 'ProgressEstimate' }
            )) {
            $inputEvidence = $evidence.Clone()
            $inputEvidence[$case.Key] = $case.Value
            @(Get-SyntheticAdmissionBlocker $inputEvidence) | Should -Be "$($case.Key): rejected"
            $inputEvidence[$case.Key] = 'Unknown'
            @(Get-SyntheticAdmissionBlocker $inputEvidence) | Should -Be "$($case.Key): incomplete"
            $inputEvidence.Remove($case.Key)
            @(Get-SyntheticAdmissionBlocker $inputEvidence) | Should -Be "$($case.Key): incomplete"
        }
        foreach ($arm in @('sol-6.1', 'sol-6.2', 'authorized-regression-adaptation')) {
            $inputEvidence = $evidence.Clone()
            $inputEvidence.InitialPrompt = "$arm`n$initialPrompt"
            @(Get-SyntheticAdmissionBlocker $inputEvidence) | Should -BeNullOrEmpty
            foreach ($prompt in @($feature, ($feature + $answerCard.Substring(0, $answerCard.Length - 10)), 'Read answer-card.json later')) {
                $inputEvidence.InitialPrompt = $prompt
                @(Get-SyntheticAdmissionBlocker $inputEvidence) | Should -Be 'InitialPrompt: missing complete frozen brief/card'
            }
        }
    }

    It 'test:ModelHarnessBenchmark.Budget preserves real authority, monitoring and the visible-target stop without requiring attribution' {
        $started = @('completed', 'failed', 'interrupted')
        Get-SyntheticBudgetBlocker $started.Count $true $true 9000 | Should -Be 'trial limit'
        Get-SyntheticBudgetBlocker 2 $false $true 9000 | Should -Be 'real approval required'
        Get-SyntheticBudgetBlocker 2 $true $false 9000 | Should -Be 'manual monitoring required'
        foreach ($visible in @($null, 9999)) {
            Get-SyntheticBudgetBlocker 2 $true $true $visible | Should -BeNullOrEmpty
        }
        foreach ($visible in @(10000, 10050)) {
            Get-SyntheticBudgetBlocker 2 $true $true $visible | Should -Be 'no next start; operator stops active work'
        }
    }
}

Describe 'Model and harness benchmark frozen fixture (offline)' {
    BeforeAll {
        $fixtureRoot = Join-Path $PSScriptRoot 'fixtures/model-harness-benchmark'
        $repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../..'))
        $node = (Get-Command node -CommandType Application -ErrorAction Stop).Source

        function Invoke-FixtureNodeTest {
            param([string[]]$Path)
            $arguments = @('--test', '--test-reporter=tap') + @($Path | ForEach-Object {
                    Join-Path $fixtureRoot $_
                })
            $output = & $node @arguments 2>&1
            $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
            ($output -join "`n") | Should -Match '# fail 0'
        }
    }

    Describe 'Model and harness benchmark comparison owner (offline)' {
            BeforeAll {
                $repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
                $compare = Join-Path $repoRoot 'scripts\skalary\Compare-ModelHarnessBenchmark.ps1'
                $recordings = Join-Path $PSScriptRoot 'fixtures\model-harness-benchmark\evaluator\synthetic'

                function New-Campaign {
                    $folder = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
                    Copy-Item -LiteralPath $recordings -Destination $folder -Recurse
                    return $folder
                }
                function Edit-Record {
                    param([string]$Folder, [string]$Name, [scriptblock]$Change)
                    $path = Join-Path $Folder $Name
                    $record = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -AsHashtable
                    & $Change $record
                    $record | ConvertTo-Json -Depth 30 | Set-Content -LiteralPath $path
                }
                function Compare-Campaign {
                    param([string]$Folder)
                    & $compare -TrialPath (Join-Path $Folder 'control.json'),(Join-Path $Folder 'current.json') `
                        -OutputPath (Join-Path $Folder 'report.md') | Out-Null
                    Get-Content -LiteralPath (Join-Path $Folder 'report.md') -Raw
                }
                function Read-Diagnostic {
                    param([string]$Folder)
                    Get-Content -LiteralPath (Join-Path $Folder 'report.md') -Raw
                }
                function New-RetainedPair {
                    $folder = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
                    [void][IO.Directory]::CreateDirectory($folder)
                    foreach ($name in @('retained-baseline', 'later-harness')) {
                        Copy-Item -LiteralPath (Join-Path $recordings $name) -Destination (Join-Path $folder $name) -Recurse
                    }
                    return $folder
                }
                function Compare-RetainedPair {
                    param([string]$Folder)
                    & $compare -TrialPath "$Folder\later-harness\current.json" `
                        -BaselineTrialPath "$Folder\retained-baseline\current.json" `
                        -OutputPath "$Folder\later-harness\report.md" | Out-Null
                    Read-Diagnostic "$Folder\later-harness"
                }
            }

            It 'test:ModelHarnessBenchmark.CatalogComparison reports public v2 evidence and refuses foreign tasks, rubrics, outcomes and v1 baselines' {
                $catalog = Join-Path $PSScriptRoot 'fixtures\model-harness-benchmark\catalog-v2\synthetic'
                $folder = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
                Copy-Item -LiteralPath $catalog -Destination $folder -Recurse
                & $compare -TaskFixture catalog-v2 -TrialPath "$folder\control.json","$folder\current.json" `
                    -OutputPath "$folder\report.md" | Out-Null
                $report = Read-Diagnostic $folder
                $report | Should -Match 'SYNTHETIC DEMO ONLY'
                $report | Should -Match 'all acceptance outcomes are public'
                $report | Should -Match 'no hidden coverage, generalization'
                $report | Should -Match '\| price-id-order \| failed \| passed \|'
                $report | Should -Match '\[public\]'
                $report | Should -Match 'Defect handling: not-exercised'
                $report | Should -Match 'incomplete: controlled source coverage'
                $report | Should -Match 'Fixed separate grader'
                $report | Should -Not -Match '\[withheld\]|Evaluator inputs are withheld'

                foreach ($case in @('foreign-task', 'missing-task', 'rubric', 'foreign-outcome', 'missing-grade')) {
                    $folder = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
                    Copy-Item -LiteralPath $catalog -Destination $folder -Recurse
                    switch ($case) {
                        foreign-task { Edit-Record $folder 'current.json' { param($r) $r.taskFixture = 'tracker-v1' } }
                        missing-task { Edit-Record $folder 'current.json' { param($r) $r.Remove('taskFixture') } }
                        rubric { Edit-Record $folder 'current.json' { param($r) $r.rubricRevision = '1' } }
                        foreign-outcome { Edit-Record $folder 'current-outcomes.json' { param($r) $r.items[0].id = 'merge-new-ids' } }
                        missing-grade { Edit-Record $folder 'current-grades.json' { param($r) $r.items = @() } }
                    }
                    { & $compare -TaskFixture catalog-v2 -TrialPath "$folder\control.json","$folder\current.json" `
                            -OutputPath "$folder\report.md" } | Should -Throw -Because $case
                    if ($case -cne 'foreign-outcome') {
                        $diagnostic = Read-Diagnostic $folder
                        $diagnostic | Should -Match 'incompatible|unavailable'
                        $diagnostic | Should -Not -Match 'Sample observation: \*\*(sample tie|observed sample improvement)'
                    }
                }
                $folder = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
                [void][IO.Directory]::CreateDirectory($folder)
                Copy-Item -LiteralPath $catalog -Destination "$folder\catalog" -Recurse
                Copy-Item -LiteralPath (Join-Path $recordings 'retained-baseline') -Destination "$folder\tracker" -Recurse
                { & $compare -TaskFixture catalog-v2 -TrialPath "$folder\catalog\current.json" `
                        -BaselineTrialPath "$folder\tracker\current.json" -OutputPath "$folder\catalog\report.md" } |
                    Should -Throw
                { & $compare -TaskFixture tracker-v1 -TrialPath "$folder\catalog\control.json","$folder\catalog\current.json" `
                        -OutputPath "$folder\catalog\tracker-report.md" } | Should -Throw
                { & $compare -TaskFixture other -TrialPath "$folder\catalog\current.json" `
                        -OutputPath "$folder\catalog\invalid.md" } | Should -Throw
            }

            It 'test:ModelHarnessBenchmark.RetainedBaseline refuses computed absolute citations across Windows volumes without accessing drives' {
                $tokens = $null; $parseErrors = $null
                $ast = [Management.Automation.Language.Parser]::ParseFile($compare, [ref]$tokens, [ref]$parseErrors)
                $parseErrors | Should -BeNullOrEmpty
                $display = $ast.Find({ param($node)
                    $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -ceq 'Display-Path'
                }, $true)
                # Exercise the production path calculation without mounting or reading another volume.
                . ([scriptblock]::Create($display.Extent.Text))
                $output = Join-Path $TestDrive 'later\report.md'
                $evidenceRoot = Join-Path $TestDrive 'baseline'
                Display-Path 'plan.md' | Should -BeExactly '../baseline/plan.md'
                if ($IsWindows) {
                    $output = 'C:\synthetic\later\report.md'
                    $evidenceRoot = 'D:\synthetic\baseline'
                    { Display-Path 'plan.md' } | Should -Throw '*citations must be relative*same filesystem volume*'
                    $evidenceRoot = 'C:\synthetic\baseline'
                    Display-Path 'plan.md' | Should -BeExactly '../baseline/plan.md'
                }
            }

            It 'test:ModelHarnessBenchmark.RetainedBaseline replays portable campaigns with repeated trial names without changing history or current accounting' {
                $folder = New-RetainedPair
                $before = @(Get-ChildItem "$folder\retained-baseline" -File | Get-FileHash | ForEach-Object Hash)
                $report = Compare-RetainedPair $folder
                $report | Should -Match 'retained-demo/current -&gt; later-demo/current'
                $report | Should -Match 'Changed axes: harness; declared: harness'
                $report | Should -Match 'Sample observation: \*\*sample tie'
                $report | Should -Match 'SYNTHETIC DEMO ONLY'
                $report | Should -Match '\.\./retained-baseline/plan.md#L2'
                $report | Should -Match 'historical spend|historical charge'
                $report | Should -Match 'unknown, not zero'
                $report | Should -Match 'Started trials: 1/3; unused slots: 2'
                $report | Should -Match '\| current \| 30 \| 0 \| 30 \|'
                $report | Should -Not -Match ([regex]::Escape($folder))
                $after = @(Get-ChildItem "$folder\retained-baseline" -File | Get-FileHash | ForEach-Object Hash)
                $after -join ',' | Should -BeExactly ($before -join ',')
                $moved = "$folder-moved"
                Move-Item -LiteralPath $folder -Destination $moved
                Remove-Item -LiteralPath "$moved\later-harness\report.md"
                (Compare-RetainedPair $moved) | Should -BeExactly $report
                { & $compare -TrialPath "$moved\later-harness\current.json" `
                        -BaselineTrialPath "$moved\retained-baseline\current.json" `
                        -OutputPath "$moved\retained-baseline\overwrite.md" } | Should -Throw '*stay inside*'

                $folder = New-RetainedPair
                Edit-Record "$folder\retained-baseline" 'campaign.json' { param($r)
                    $r.Remove('usageOmitted')
                    $r.usageComplete = $true
                    $r.usage = @(@{ id = 'current-root'; trialId = 'current'; kind = 'root'
                        afterTrial = 1; credits = 9999; settled = $true; evidence = @('evidence.md#L5') })
                }
                Edit-Record "$folder\retained-baseline" 'current.json' { param($r) $r.usageComplete = $true }
                $report = Compare-RetainedPair $folder
                $report | Should -Match 'distinct historical charge records: 1'
                $report | Should -Match '\| current \| 30 \| 0 \| 30 \|'
                $report | Should -Not -Match '10029|observed attributed usage reached'
            }

            It 'test:ModelHarnessBenchmark.RetainedBaseline retains fourth-current-start rejection and unknown current spend independently of history' {
                $folder = New-RetainedPair
                Edit-Record "$folder\later-harness" 'campaign.json' { param($r)
                    $r.startedTrials += @{ id = 'second'; status = 'failed' },
                        @{ id = 'third'; status = 'interrupted' }, @{ id = 'fourth'; status = 'failed' }
                }
                { Compare-RetainedPair $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                $report = Read-Diagnostic "$folder\later-harness"
                $report | Should -Match 'fourth-trial admission is refused'
                $report | Should -Match 'Started trials: 4/3; unused slots: 0'
                $report | Should -Match 'Started trial fourth has no record'
                $folder = New-RetainedPair
                Edit-Record "$folder\later-harness" 'campaign.json' { param($r)
                    $r.usage = @(); $r.usageComplete = $false; $r.usageOmitted = 'private usage omitted'
                }
                Edit-Record "$folder\later-harness" 'current.json' { param($r) $r.usageComplete = $false }
                $report = Compare-RetainedPair $folder
                $report | Should -Match 'sample tie'
                $report | Should -Match '\| current \| unknown \| unknown \| unknown \|'
            }

            It 'test:ModelHarnessBenchmark.RetainedBaseline refuses missing, crossing, linked, secret-bearing and mixed-origin evidence' {
                foreach ($case in @('missing', 'cross-root', 'current-cross-root', 'absolute', 'secret',
                        'origin', 'membership', 'same-campaign', 'account', 'omission', 'legacy', 'conflicting-usage')) {
                    $folder = New-RetainedPair
                    $old = "$folder\retained-baseline"
                    $new = "$folder\later-harness"
                    $expected = switch ($case) {
                        missing {
                            Remove-Item -LiteralPath "$old\grades.json"
                            '*does not exist*'
                        }
                        cross-root {
                            Edit-Record $old 'current.json' { param($r) $r.setupEvidence = @('../later-harness/evidence.md#L2') }
                            '*stay inside*'
                        }
                        current-cross-root {
                            Edit-Record $new 'current.json' { param($r) $r.planPath = '../retained-baseline/plan.md' }
                            '*stay inside*'
                        }
                        absolute {
                            Edit-Record $old 'current.json' { param($r) $r.planPath = "$old\plan.md" }
                            '*campaign-relative*'
                        }
                        secret {
                            Add-Content "$old\plan.md" ('-----BEGIN ' + 'PRIVATE KEY-----' + "`nsynthetic-test")
                            '*high-confidence secret*'
                        }
                        origin {
                            Edit-Record $old 'campaign.json' { param($r) $r.origin = 'live' }
                            '*synthetic/live*'
                        }
                        membership {
                            Edit-Record $old 'campaign.json' { param($r) $r.startedTrials[0].id = 'another' }
                            '*absent from*'
                        }
                        same-campaign {
                            Edit-Record $old 'campaign.json' { param($r) $r.id = 'later-demo' }
                            '*original distinct identity*'
                        }
                        account {
                            Edit-Record $old 'campaign.json' { param($r)
                                $r.Remove('usageOmitted')
                                $r.accountUsageObservations = @(@{ afterTrial = 1; credits = 100; evidence = @('evidence.md#L5') })
                            }
                            '*omit account telemetry*'
                        }
                        omission {
                            Edit-Record $old 'current.json' { param($r) $r.usageComplete = $true }
                            '*omitted usage incomplete*'
                        }
                        legacy {
                            Edit-Record $old 'current.json' { param($r)
                                foreach ($field in @('roles', 'grader', 'projection', 'loadMode')) { $r.Remove($field) }
                            }
                            '*invalid/incomplete/incompatible*'
                        }
                        conflicting-usage {
                            Edit-Record $old 'campaign.json' { param($r)
                                $r.Remove('usageOmitted')
                                $r.usage = @(
                                    @{ id = 'duplicate'; trialId = 'current'; kind = 'root'; afterTrial = 1
                                        credits = 1; settled = $true; evidence = @('evidence.md#L5') }
                                    @{ id = 'duplicate'; trialId = 'current'; kind = 'root'; afterTrial = 1
                                        credits = 2; settled = $true; evidence = @('evidence.md#L5') }
                                )
                            }
                            '*invalid/incomplete/incompatible*'
                        }
                    }
                    { Compare-RetainedPair $folder } | Should -Throw $expected -Because $case
                }
                $folder = New-RetainedPair
                { & $compare -TrialPath "$folder\later-harness\current.json" `
                        -BaselineTrialPath "$folder\later-harness\current.json" `
                        -OutputPath "$folder\later-harness\report.md" } | Should -Throw '*separate and disjoint*'
                $linkType = if ($IsWindows) { 'Junction' } else { 'SymbolicLink' }
                $null = New-Item -ItemType $linkType -Path "$folder\linked" -Target "$folder\retained-baseline"
                try {
                    { & $compare -TrialPath "$folder\later-harness\current.json" `
                            -BaselineTrialPath "$folder\linked\current.json" `
                            -OutputPath "$folder\later-harness\report.md" } | Should -Throw '*link or reparse point*'
                }
                finally { Remove-Item -LiteralPath "$folder\linked" -Force }
            }

            It 'test:ModelHarnessBenchmark.Comparability compares structured role, grading and projection identities instead of free-form labels' {
                foreach ($case in @('model', 'skill', 'settings', 'load-mode', 'grader', 'missing-role', 'projection', 'main-mismatch')) {
                    $folder = New-RetainedPair
                    $oldRecord = Get-Content "$folder\retained-baseline\current.json" -Raw | ConvertFrom-Json -AsHashtable
                    Edit-Record "$folder\later-harness" 'current.json' { param($r)
                        $r.harness = $oldRecord.harness
                        switch ($case) {
                            model {
                                $r.modelPolicy.model = 'gpt-6.1-sol'
                                foreach ($role in $r.roles.Values) { $role.request.model = 'gpt-6.1-sol' }
                                $r.comparison = 'model'
                            }
                            skill { $r.projection.PayloadSha256 = 'b' * 64; $r.comparison = 'skill' }
                            settings { $r.roles.worker.request.reasoning_effort = 'medium'; $r.comparison = 'confounded' }
                            load-mode { $r.loadMode = 'native-plugin'; $r.projection = $null; $r.comparison = 'confounded' }
                            grader { $r.grader.revision = 'changed'; $r.comparison = 'confounded' }
                            missing-role { $r.roles.Remove('worker') }
                            projection { $r.projection.Revision = 'b' * 40 }
                            main-mismatch { $r.modelPolicy.model = 'auto' }
                        }
                    }
                    if ($case -ceq 'skill') {
                        Edit-Record "$folder\later-harness" 'source-coverage.json' { param($r) $r.projection.PayloadSha256 = 'b' * 64 }
                    }
                    switch ($case) {
                        { $_ -in @('model', 'skill') } {
                            Compare-RetainedPair $folder | Should -Match "Changed axes: $case; declared: $case"
                        }
                        { $_ -in @('settings', 'load-mode') } {
                            Compare-RetainedPair $folder | Should -Match 'CONFOUNDED: descriptive differences only'
                        }
                        grader {
                            { Compare-RetainedPair $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                            Read-Diagnostic "$folder\later-harness" | Should -Match 'incompatible fixed grader'
                        }
                        missing-role { { Compare-RetainedPair $folder } | Should -Throw '*Missing benchmark field: worker*' }
                        projection { { Compare-RetainedPair $folder } | Should -Throw '*Projection requires*' }
                        main-mismatch { { Compare-RetainedPair $folder } | Should -Throw '*contradicts modelPolicy*' }
                    }
                }
                $folder = New-RetainedPair
                Edit-Record "$folder\later-harness" 'current.json' { param($r)
                    $r.roles = [ordered]@{
                        'internal-review' = $r.roles.'internal-review'; worker = $r.roles.worker; main = $r.roles.main
                    }
                    $r.roles.main.request = [ordered]@{ context_tier = 'default'; reasoning_effort = 'high'; model = 'gpt-6.2-sol' }
                }
                Compare-RetainedPair $folder | Should -Match 'Changed axes: harness; declared: harness'
                $folder = New-RetainedPair
                foreach ($name in @('retained-baseline', 'later-harness')) {
                    Edit-Record "$folder\$name" 'current.json' { param($r)
                        $r.grader = @{ method = 'model'; revision = 'fixed-grading-prompt'
                            request = @{ model = 'fixed-grader'; temperature = 0.2; deterministic = $true } }
                    }
                }
                Compare-RetainedPair $folder | Should -Match 'sample tie'
                Remove-Item -LiteralPath "$folder\later-harness\report.md"
                Edit-Record "$folder\later-harness" 'current.json' { param($r)
                    $r.grader.request.temperature = 0.3; $r.comparison = 'confounded'
                }
                { Compare-RetainedPair $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                Read-Diagnostic "$folder\later-harness" | Should -Match 'incompatible fixed grader'
            }

            It 'test:ModelHarnessBenchmark.Comparability keeps equal source bytes compatible across origin and canary evidence' {
                foreach ($case in @('later-origin', 'earlier-origin', 'canary-then-origin', 'origin-then-canary')) {
                    $folder = New-RetainedPair
                    $arm = if ($case -ceq 'earlier-origin') { 'retained-baseline' } else { 'later-harness' }
                    Edit-Record "$folder\$arm" 'source-coverage.json' { param($r)
                        $origin = $r.contexts[0] | ConvertTo-Json -Depth 12 | ConvertFrom-Json -AsHashtable
                        $origin.id = 'synthetic-origin-context'
                        $origin.resources[0].kind = 'origin'
                        $origin.resources[0].Remove('marker')
                        switch ($case) {
                            { $_ -in @('later-origin', 'earlier-origin') } { $r.contexts[0].resources[0] = $origin.resources[0] }
                            canary-then-origin { $r.contexts += $origin }
                            origin-then-canary { $r.contexts = @($origin) + $r.contexts }
                        }
                    }
                    Compare-RetainedPair $folder | Should -Match 'Sample observation: \*\*sample tie' -Because $case
                }
            }

            It 'test:ModelHarnessBenchmark.Comparability rejects missing legacy mismatched and unconfined retained coverage without granting live authority' {
                foreach ($case in @('missing', 'projection', 'resource', 'role', 'context', 'helper', 'citation', 'incompatible', 'hash', 'marker', 'origin-hash', 'context-hash', 'context-marker')) {
                    $folder = New-RetainedPair
                    if ($case -ceq 'missing') {
                        Edit-Record "$folder\later-harness" 'current.json' { param($r) $r.Remove('sourceCoveragePath') }
                    } else {
                        Edit-Record "$folder\later-harness" 'source-coverage.json' { param($r)
                            switch ($case) {
                                projection { $r.projection.PayloadSha256 = 'f' * 64 }
                                resource { $r.contexts[0].resources = @($r.contexts[0].resources[0]) }
                                role { $r.contexts = @($r.contexts[0]) }
                                context { $r.contexts[1].id = $r.contexts[0].id }
                                helper { $r.contexts[0].resources[1].kind = 'canary' }
                                hash { $r.contexts[0].resources[0].sha256 = 'f' * 64 }
                                marker { $r.contexts[0].resources[0].marker = 'skalary-canary:ffffffffffffffff' }
                                origin-hash {
                                    $r.contexts[0].resources[0].kind = 'origin'
                                    $r.contexts[0].resources[0].Remove('marker')
                                    $r.contexts[0].resources[0].sha256 = 'f' * 64
                                }
                                { $_ -in @('context-hash', 'context-marker') } {
                                    $conflict = $r.contexts[0] | ConvertTo-Json -Depth 12 | ConvertFrom-Json -AsHashtable
                                    $conflict.id = 'synthetic-conflicting-context'
                                    $origin = $r.contexts[0] | ConvertTo-Json -Depth 12 | ConvertFrom-Json -AsHashtable
                                    $origin.id = 'synthetic-origin-context'
                                    $origin.resources[0].kind = 'origin'
                                    $origin.resources[0].Remove('marker')
                                    if ($case -ceq 'context-hash') { $conflict.resources[0].sha256 = 'f' * 64 }
                                    else { $conflict.resources[0].marker = 'skalary-canary:ffffffffffffffff' }
                                    $r.contexts += $origin, $conflict
                                }
                                citation { $r.contexts[0].resources[0].evidence = @('../retained-baseline/evidence.md#L2') }
                                incompatible {
                                    $r.contexts[0].required[1] = '.github/skills/ci/scripts/PlanState.psm1'
                                    $r.contexts[0].resources[1].resource = '.github/skills/ci/scripts/PlanState.psm1'
                                }
                            }
                        }
                    }
                    { Compare-RetainedPair $folder } | Should -Throw -Because $case
                    if (Test-Path "$folder\later-harness\report.md") {
                        $report = Read-Diagnostic "$folder\later-harness"
                        $report | Should -Not -Match 'Sample observation: \*\*(sample tie|observed sample improvement)'
                        $report | Should -Match 'incomplete'
                    }
                }
                $legacy = New-Campaign
                foreach ($name in @('control', 'current')) {
                    Edit-Record $legacy "$name-grades.json" { param($r) foreach ($item in $r.items) { $item.value = 2 } }
                    Edit-Record $legacy "$name-outcomes.json" { param($r) foreach ($item in $r.items) { $item.value = 'passed' } }
                }
                $report = Compare-Campaign $legacy
                $report | Should -Match 'incomplete: controlled source coverage'
                $report | Should -Not -Match 'Sample observation: \*\*(sample tie|observed sample improvement)'
                $folder = New-RetainedPair
                foreach ($name in @('retained-baseline', 'later-harness')) {
                    Edit-Record "$folder\$name" 'source-coverage.json' { param($r)
                        $r.contexts[2].required[2] = '.github/agents/scripts/Get-ReviewScope.ps1'
                        $r.contexts[2].resources[2].resource = '.github/agents/scripts/Get-ReviewScope.ps1'
                    }
                }
                $report = Compare-RetainedPair $folder
                $report | Should -Match 'sample tie'
                $report | Should -Match 'never live dispatch authority'
                $report | Should -Match 'exclusive loading.*remain unknown'
            }

            It 'test:ModelHarnessBenchmark.QualityReport cannot hide historical failures or missing grades behind a later harness' {
                $folder = New-RetainedPair
                Edit-Record "$folder\retained-baseline" 'campaign.json' { param($r) $r.startedTrials[0].status = 'interrupted' }
                $report = Compare-RetainedPair $folder
                $report | Should -Match 'outcome recovery without a rubric gain'
                $report | Should -Not -Match 'Sample observation: \*\*sample tie'
                $folder = New-RetainedPair
                Edit-Record "$folder\retained-baseline" 'grades.json' { param($r) $r.items = @() }
                { Compare-RetainedPair $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                Read-Diagnostic "$folder\later-harness" | Should -Match 'Sample observation: \*\*incomplete'
            }

            It 'test:ModelHarnessBenchmark.Comparability separates skill, model and harness changes and refuses drift' {
                $folder = New-Campaign
                $report = Compare-Campaign $folder
                $report | Should -Match 'SYNTHETIC DEMO ONLY'
                $report | Should -Match 'Changed axes: skill; declared: skill'
                $report | Should -Match 'Observed routing: unknown'
                $report | Should -Match 'Requested model policy:.*hydrafusion'
                $report | Should -Match 'Delegation: one child and direct review'

                foreach ($field in @('taskRevision', 'rubricRevision', 'instructionsRevision')) {
                    $folder = New-Campaign
                    Edit-Record $folder 'current.json' { param($r)
                        $r[$field] = if ($field -eq 'taskRevision') { '1' * 40 } else { 'different' }
                    }

                    { Compare-Campaign $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                    Read-Diagnostic $folder | Should -Match 'incompatible'
                }
                foreach ($axis in @('model', 'harness')) {
                    $folder = New-Campaign
                    Edit-Record $folder 'current.json' { param($r)
                        if ($axis -eq 'model') { $r.modelPolicy.model = 'candidate-model' }
                        else { $r.harness.appBuild = 'another-build' }
                    }
                    { Compare-Campaign $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                    Read-Diagnostic $folder | Should -Match 'unlabelled setup change'
                    Edit-Record $folder 'current.json' { param($r) $r.comparison = 'confounded' }
                    & $compare -TrialPath "$folder\control.json","$folder\current.json" -OutputPath "$folder\confounded.md"
                    Get-Content "$folder\confounded.md" -Raw | Should -Match 'CONFOUNDED: descriptive differences only'

                    $folder = New-Campaign
                    Edit-Record $folder 'current.json' { param($r)
                        $r.skills = @{ revision = 'none'; pluginRevision = 'none'; sourceRevision = 'none' }
                        $r.comparison = $axis
                        if ($axis -eq 'model') { $r.modelPolicy.model = 'candidate-model' }
                        else { $r.harness.runtimeVersion = 'another-runtime' }
                    }
                    Compare-Campaign $folder | Should -Match "Changed axes: $axis; declared: $axis"
                }
                $folder = New-Campaign
                Edit-Record $folder 'current.json' { param($r) $r.origin = 'live' }
                { Compare-Campaign $folder } | Should -Throw '*synthetic/live*'
                $folder = New-Campaign
                foreach ($file in @('campaign.json', 'control.json', 'current.json')) {
                    Edit-Record $folder $file { param($r) $r.origin = 'live' }
                }
                $report = Compare-Campaign $folder
                $report | Should -Match 'comparison - LIVE'
                $report | Should -Match 'Next paid action: BLOCKED'
                $report | Should -Not -Match 'SYNTHETIC DEMO ONLY'

                $folder = New-Campaign
                foreach ($file in @('control.json', 'current.json')) {
                    Edit-Record $folder $file { param($r) $r.rubricRevision = '2' }
                }
                { Compare-Campaign $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                Read-Diagnostic $folder | Should -Match 'incompatible frozen rubric revision'

                $folder = New-Campaign
                Copy-Item "$folder\current.json" "$folder\adapted.json"
                Copy-Item "$folder\current-grades.json" "$folder\adapted-grades.json"
                Copy-Item "$folder\current-outcomes.json" "$folder\adapted-outcomes.json"
                Edit-Record $folder 'adapted.json' { param($r)
                    $r.id = 'adapted'; $r.arm = 'adapted-skills'; $r.skills.revision = 'candidate-demo-1'
                    $r.gradesPath = 'adapted-grades.json'; $r.outcomesPath = 'adapted-outcomes.json'
                }
                foreach ($file in @('adapted-grades.json', 'adapted-outcomes.json')) {
                    Edit-Record $folder $file { param($r) $r.trialId = 'adapted' }
                }
                Edit-Record $folder 'campaign.json' { param($r)
                    $r.accountUsageObservations[1].credits = 6500
                    $r.startedTrials += @{ id = 'adapted'; status = 'completed' }
                    $r.usage += @{ id = 'adapted-root'; trialId = 'adapted'; kind = 'root'
                        afterTrial = 3; credits = 100; settled = $true; evidence = @('evidence.md#L9') }
                }
                & $compare -TrialPath "$folder\adapted.json","$folder\current.json","$folder\control.json" -OutputPath "$folder\report.md"
                $report = Read-Diagnostic $folder
                ([regex]::Matches($report, 'Sample observation:')).Count | Should -Be 3
                $report | Should -Match 'Started trials: 3/3; unused slots: 0'
                $report | Should -Match '\| adapted \| 100 \| 20 \| 390 \|'

                $unadaptedSkills = (Get-Content "$folder\current.json" -Raw | ConvertFrom-Json -AsHashtable).skills
                Edit-Record $folder 'control.json' { param($r) $r.skills = $unadaptedSkills }
                Edit-Record $folder 'current.json' { param($r)
                    $r.modelPolicy.model = 'candidate-model'; $r.comparison = 'model'
                }
                Edit-Record $folder 'adapted.json' { param($r) $r.modelPolicy.model = 'candidate-model' }
                Edit-Record $folder 'adapted-grades.json' { param($r) $r.items[4].value = 2 }
                & $compare -TrialPath "$folder\adapted.json","$folder\control.json","$folder\current.json" -OutputPath "$folder\transitions.md"
                $report = Get-Content "$folder\transitions.md" -Raw
                ([regex]::Matches($report, 'Sample observation:')).Count | Should -Be 3
                $report | Should -Match 'Changed axes: model; declared: model'
                $report | Should -Match 'Changed axes: skill; declared: skill'
                $report | Should -Match 'Changed axes: skill, model; derived: confounded \(verified adjacent transitions\)'
                $report | Should -Match '\| adapted \| 100 \| 20 \| 390 \|'
                $adaptation = [regex]::Match($report, '(?s)### current -&gt; adapted\s+(.*?)(?=### )').Groups[1].Value
                $adaptation | Should -Match 'incomplete: controlled source coverage'
                $adaptation | Should -Not -Match 'CONFOUNDED'

                Edit-Record $folder 'adapted.json' { param($r) $r.comparison = 'model' }
                { & $compare -TrialPath "$folder\control.json","$folder\current.json","$folder\adapted.json" -OutputPath "$folder\invalid-transition.md" } |
                    Should -Throw '*invalid/incomplete/incompatible*'
                $invalid = Get-Content "$folder\invalid-transition.md" -Raw
                $invalid | Should -Match 'incompatible/unlabelled setup change'
                $invalid | Should -Match 'derived comparison requires verified adjacent transitions'
                Edit-Record $folder 'adapted.json' { param($r) $r.comparison = 'skill' }
                Edit-Record $folder 'current.json' { param($r) $r.taskRevision = '1' * 40 }
                { & $compare -TrialPath "$folder\control.json","$folder\current.json","$folder\adapted.json" -OutputPath "$folder\intermediate-drift.md" } |
                    Should -Throw '*invalid/incomplete/incompatible*'
                Get-Content "$folder\intermediate-drift.md" -Raw |
                    Should -Match 'derived comparison requires verified adjacent transitions'
            }

            It 'test:ModelHarnessBenchmark.QualityReport preserves dimension regressions, outcomes, missing evidence and single-sample limits' {
                $folder = New-Campaign
                $report = Compare-Campaign $folder
                $report | Should -Match 'These precautions do not enforce filesystem or credential isolation'
                $report | Should -Match 'Evaluator inputs are withheld from prompts and trial worktrees but remain host-accessible in principle'
                $report | Should -Match 'observed leakage or prohibited access contaminates the trial and consumes its start'
                $report | Should -Match '\| Implementation simplicity \| 2 \| 1 \| -1 \|'
                $report | Should -Match '\| invalid-records \| failed \| passed \|'
                $report | Should -Match 'mixed: improvement and regression signals'
                $report | Should -Match 'Overall: \*\*inconclusive\*\*'
                $report | Should -Match 'current-plan.md#L3'
                $report | Should -Match 'Defect handling: corrected'
                $report | Should -Match '\[visible-and-withheld\]'

                $folder = New-Campaign
                Edit-Record $folder 'current-grades.json' { param($r) $r.items[4].value = 2 }
                Compare-Campaign $folder | Should -Match 'incomplete: controlled source coverage'
                foreach ($failure in @('outcome', 'scope', 'interrupted')) {
                    $folder = New-Campaign
                    Edit-Record $folder 'current-grades.json' { param($r) $r.items[4].value = 2 }
                    switch ($failure) {
                        outcome { Edit-Record $folder 'current-outcomes.json' { param($r) $r.items[0].value = 'failed' } }
                        scope { Edit-Record $folder 'current.json' { param($r) $r.scopeViolation = $true } }
                        interrupted { Edit-Record $folder 'campaign.json' { param($r) $r.startedTrials[1].status = 'interrupted' } }
                    }
                    $report = Compare-Campaign $folder
                    $report | Should -Match 'mixed: improvement and regression signals'
                    $report | Should -Not -Match 'observed sample improvement'
                }
                $folder = New-Campaign
                $currentGrades = Get-Content "$folder\current-grades.json" -Raw | ConvertFrom-Json -AsHashtable
                Edit-Record $folder 'control-grades.json' { param($r) $r.items = $currentGrades.items }
                Edit-Record $folder 'control-outcomes.json' { param($r) $r.items[6].value = 'passed' }
                Edit-Record $folder 'current.json' { param($r) $r.defectHandling = 'not-exercised' }
                $report = Compare-Campaign $folder
                $report | Should -Match 'incomplete: controlled source coverage'
                $report | Should -Match 'Defect handling: not-exercised'

                foreach ($file in @('current-grades.json', 'current-outcomes.json')) {
                    $folder = New-Campaign
                    Edit-Record $folder $file { param($r) $r.items = @() }
                    { Compare-Campaign $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                    $report = Read-Diagnostic $folder
                    $report | Should -Match 'unavailable'
                    $report | Should -Match 'Sample observation: \*\*incomplete'
                    $folder = New-Campaign
                    Edit-Record $folder $file { param($r)
                        $duplicate = $r.items[0].Clone()
                        $duplicate.value = if ($file -eq 'current-grades.json') { 0 } else { 'failed' }
                        $r.items += $duplicate
                    }
                    { Compare-Campaign $folder } | Should -Throw '*duplicate result*'
                    $folder = New-Campaign
                    Edit-Record $folder $file { param($r) $r.trialId = 'control' }
                    { Compare-Campaign $folder } | Should -Throw '*another trial*'
                }
                $folder = New-Campaign
                Edit-Record $folder 'current.json' { param($r) $r.planPath = $null }
                { Compare-Campaign $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                Read-Diagnostic $folder | Should -Match 'planPath unavailable'
                $folder = New-Campaign
                Edit-Record $folder 'current-grades.json' { param($r) $r.items[0].evidence = @() }
                { Compare-Campaign $folder } | Should -Throw '*citations*'
                $folder = New-Campaign
                Edit-Record $folder 'current-grades.json' { param($r) $r.items[0].value = '2' }
                { Compare-Campaign $folder } | Should -Throw '*integer 0-2*'
            }

            It 'test:ModelHarnessBenchmark.Budget reports unknown spend without losing quality and still rejects conflicting usage or fourth starts' {
                $folder = New-Campaign
                $report = Compare-Campaign $folder
                $report | Should -Match 'Identical duplicate call records ignored: 1'
                $report | Should -Match '\| control \| 110 \| 15 \| 125 \|'
                $report | Should -Match '\| current \| 160 \| 20 \| 290 \|'
                $report | Should -Not -Match 'Remaining of 10000|9710|9875'
                $report | Should -Match 'Account-usage observations \(unattributed to this campaign\)'
                $report | Should -Match '\| 2 \| 10050 \| evidence.md#L9 \|'
                $report | Should -Match 'Account checkpoint 2: visible usage reached.*no next start.*operator must stop active work'
                $report | Should -Match 'not a hard cap or guaranteed maximum'
                $report | Should -Match 'Delayed or unattributed charges may exceed it. Earlier stopping is allowed'
                foreach ($kind in @('root', 'child', 'review', 'grader', 'adaptation')) { $report | Should -Match "\| $kind \|" }
                $folder = New-Campaign
                Edit-Record $folder 'campaign.json' { param($r)
                    $r.usage += @{ id = 'canary-setup'; trialId = $null; kind = 'root'; afterTrial = 0
                        credits = $null; settled = $false; evidence = @('evidence.md#L5') }
                }
                $report = Compare-Campaign $folder
                $report | Should -Match 'Started trials: 2/3; unused slots: 1'
                $report | Should -Match 'exact trial/campaign totals unknown \(unavailable\)'
                $report | Should -Not -Match '\| current \| 160 \| 20 \| 290 \|'
                foreach ($case in @('missing', 'empty', 'pending', 'unknown', 'campaign-incomplete', 'trial-incomplete')) {
                    $folder = New-Campaign
                    if ($case -eq 'trial-incomplete') {
                        Edit-Record $folder 'current.json' { param($r) $r.usageComplete = $false }
                    }
                    else {
                        Edit-Record $folder 'campaign.json' { param($r)
                            switch ($case) {
                                missing { $r.usage = @($r.usage | Where-Object trialId -CNE 'current') }
                                empty { $r.usage = @() }
                                pending { $r.usage[0].settled = $false }
                                unknown { $r.usage[0].credits = $null }
                                campaign-incomplete { $r.usageComplete = $false }
                            }
                        }
                    }
                    $report = Compare-Campaign $folder
                    $report | Should -Match 'exact trial/campaign totals unknown \(unavailable\)'
                    $report | Should -Match '\| current \| unknown \| unknown \| unknown \|'
                    $report | Should -Match 'mixed: improvement and regression signals'
                    $report | Should -Match '\| invalid-records \| failed \| passed \|'
                    $report | Should -Match '\| 2 \| 10050 \| evidence.md#L9 \|'
                    $report | Should -Not -Match '\| current \| 160 \| 20 \| 290 \|'
                    $report | Should -Not -Match 'Remaining of 10000|9710|9875'
                    if ($case -eq 'empty') {
                        Edit-Record $folder 'current-grades.json' { param($r) $r.items = @() }
                        { & $compare -TrialPath "$folder\control.json","$folder\current.json" -OutputPath "$folder\bad-quality.md" } |
                            Should -Throw '*invalid/incomplete/incompatible*'
                    }
                }
                $folder = New-Campaign
                Edit-Record $folder 'campaign.json' { param($r) $r.usage[-1].credits = 999 }
                { Compare-Campaign $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                Read-Diagnostic $folder | Should -Match 'Conflicting duplicate usage call'
                foreach ($credits in @(9810, 10000)) {
                    $folder = New-Campaign
                    Edit-Record $folder 'campaign.json' { param($r)
                        $r.usage[0].credits = $credits
                        if ($credits -eq 10000) { $r.accountUsageObservations[0].credits = 10000 }
                    }
                    $report = Compare-Campaign $folder
                    $report | Should -Match "\| current \| 160 \| 20 \| $($credits + 190) \|"
                    $report | Should -Match 'observed attributed usage reached.*no next start.*operator must stop active work'
                    if ($credits -eq 10000) {
                        $report | Should -Match '(?m)^\| control \| 10010 \| 15 \| 10025 \|\r?\n\| current \| 160 \| 20 \| 10190 \|\r?\n\r?\n- control: observed attributed usage reached.*no next start.*operator must stop active work'
                        $report | Should -Match '(?m)^\| 1 \| 10000 \| evidence\.md#L9 \|\r?\n\| 2 \| 10050 \| evidence\.md#L9 \|\r?\n\r?\n- Account checkpoint 1: visible usage reached.*no next start.*operator must stop active work'
                    }
                }
                $folder = New-Campaign
                Edit-Record $folder 'campaign.json' { param($r)
                    $r.Remove('accountUsageObservations'); $r.usage = @(); $r.usageComplete = $false
                }
                $report = Compare-Campaign $folder
                $report | Should -Match 'Account usage: unknown; no observations supplied'
                $report | Should -Match 'mixed: improvement and regression signals'
                $folder = New-Campaign
                Edit-Record $folder 'campaign.json' { param($r)
                    $r.startedTrials[0].status = 'failed'
                    $r.startedTrials[1].status = 'interrupted'
                    $r.startedTrials += @{ id = 'third'; status = 'failed' }, @{ id = 'fourth'; status = 'interrupted' }
                }
                { Compare-Campaign $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                $report = Read-Diagnostic $folder
                $report | Should -Match 'fourth-trial admission is refused'
                $report | Should -Match 'Started trials: 4/3; unused slots: 0'
                $folder = New-Campaign
                Edit-Record $folder 'campaign.json' { param($r) $r.usage[0].trialId = 'foreign' }
                { Compare-Campaign $folder } | Should -Throw '*unknown trial attribution*'
                $folder = New-Campaign
                Edit-Record $folder 'campaign.json' { param($r) $r.usage[0].credits = -1 }
                { Compare-Campaign $folder } | Should -Throw '*nonnegative*'
            }

            It 'test:ModelHarnessBenchmark.Budget validates separate account observations without turning them into campaign spend' {
                foreach ($observations in @(@(), @(
                            @{ afterTrial = 2; credits = 10000; evidence = @('evidence.md#L9') }
                            @{ afterTrial = 1; credits = 9999; evidence = @('evidence.md#L9') }
                            @{ afterTrial = 2; credits = 10000; evidence = @('evidence.md#L9') }
                        ))) {
                    $folder = New-Campaign
                    Edit-Record $folder 'campaign.json' { param($r) $r.accountUsageObservations = $observations }
                    $report = Compare-Campaign $folder
                    $report | Should -Match '\| current \| 160 \| 20 \| 290 \|'
                    $report | Should -Not -Match 'Remaining of 10000'
                    if ($observations.Count) {
                        ([regex]::Matches($report, '\| 2 \| 10000 \|')).Count | Should -Be 1
                        $report | Should -Match 'Account checkpoint 2: visible usage reached'
                    }
                    else { $report | Should -Match 'Account usage: unknown' }
                }
                foreach ($case in @('not-array', 'missing-field', 'invalid-ordinal', 'fractional-ordinal',
                        'negative', 'string-credits', 'null-credits', 'nonfinite', 'conflict', 'decrease', 'bad-citation')) {
                    $folder = New-Campaign
                    Edit-Record $folder 'campaign.json' { param($r)
                        switch ($case) {
                            not-array { $r.accountUsageObservations = @{} }
                            missing-field { $r.accountUsageObservations[0].Remove('credits') }
                            invalid-ordinal { $r.accountUsageObservations[0].afterTrial = 3 }
                            fractional-ordinal { $r.accountUsageObservations[0].afterTrial = 0.5 }
                            negative { $r.accountUsageObservations[0].credits = -1 }
                            string-credits { $r.accountUsageObservations[0].credits = '6000' }
                            null-credits { $r.accountUsageObservations[0].credits = $null }
                            nonfinite { $r.accountUsageObservations[0].credits = [double]::PositiveInfinity }
                            conflict { $r.accountUsageObservations += @{ afterTrial = 1; credits = 6001; evidence = @('evidence.md#L9') } }
                            decrease { $r.accountUsageObservations[1].credits = 5999 }
                            bad-citation { $r.accountUsageObservations[0].evidence = @('evidence.md#L99999') }
                        }
                    }
                    { Compare-Campaign $folder } | Should -Throw
                }
            }

            It 'test:ModelHarnessBenchmark.OfflineBoundary reads data only and refuses escaping, linked, secret or malformed evidence' {
                $folder = New-Campaign
                $name = Split-Path $folder -Leaf
                $processDirectory = [Environment]::CurrentDirectory
                Push-Location -LiteralPath (Split-Path $folder -Parent)
                try {
                    [Environment]::CurrentDirectory | Should -BeExactly $processDirectory
                    (Get-Location).ProviderPath | Should -Not -Be $processDirectory
                    & $compare -TrialPath "$name\control.json","$name\current.json" -OutputPath "$name\relative-report.md"
                    Get-Content "$folder\relative-report.md" -Raw | Should -Match 'SYNTHETIC DEMO ONLY'
                    { & $compare -TrialPath "$name\control.json","$name\current.json" -OutputPath "$name\relative-report.md" } |
                        Should -Throw '*must be new*'
                    { & $compare -TrialPath "$name\control.json","$name\current.json" -OutputPath "$name\..\escape.md" } |
                        Should -Throw '*stay inside*'
                    Test-Path -LiteralPath 'escape.md' | Should -BeFalse
                    [Environment]::CurrentDirectory | Should -BeExactly $processDirectory
                }
                finally { Pop-Location }

                $folder = New-Campaign
                $before = @(Get-ChildItem $folder -File | Get-FileHash | ForEach-Object Hash)
                Compare-Campaign $folder | Should -Match 'Next paid action: BLOCKED'
                $after = @(Get-ChildItem $folder -File | Where-Object Name -NE 'report.md' | Get-FileHash | ForEach-Object Hash)
                $after -join ',' | Should -BeExactly ($before -join ',')
                { Compare-Campaign $folder } | Should -Throw '*must be new*'
                { & $compare -TrialPath "$folder\control.json","$folder\current.json" -OutputPath "$folder\..\escape.md" } |
                    Should -Throw '*stay inside*'
                $folder = New-Campaign
                Edit-Record $folder 'current.json' { param($r) $r.planPath = '..\outside.md' }
                { Compare-Campaign $folder } | Should -Throw '*stay inside*'
                $folder = New-Campaign
                Edit-Record $folder 'current-grades.json' { param($r) $r.items[0].evidence = @('evidence.md#L99999') }
                { Compare-Campaign $folder } | Should -Throw '*outside the retained file*'
                $folder = New-Campaign
                Set-Content "$folder\current.json" '{ invalid'
                { Compare-Campaign $folder } | Should -Throw '*Malformed benchmark JSON*'
                $folder = New-Campaign
                Edit-Record $folder 'current.json' { param($r) $r.gradesPath = 'missing.json' }
                { Compare-Campaign $folder } | Should -Throw '*does not exist*'
                $folder = New-Campaign
                Add-Content "$folder\evidence.md" ('-----BEGIN ' + 'PRIVATE KEY-----' + "`nlocal-test-material")
                { Compare-Campaign $folder } | Should -Throw '*high-confidence secret*'
                $folder = New-Campaign
                $target = Join-Path $TestDrive 'link-target'
                New-Item -ItemType Directory $target | Out-Null
                Copy-Item "$folder\evidence.md" "$target\evidence.md"
                $linkType = if ($IsWindows) { 'Junction' } else { 'SymbolicLink' }
                New-Item -ItemType $linkType -Path "$folder\linked" -Target $target | Out-Null
                Edit-Record $folder 'current.json' { param($r) $r.setupEvidence = @('linked/evidence.md#L1') }
                { Compare-Campaign $folder } | Should -Throw '*link or reparse point*'

                $tokens = $null; $parseErrors = $null
                $ast = [Management.Automation.Language.Parser]::ParseFile($compare, [ref]$tokens, [ref]$parseErrors)
                $parseErrors | Should -BeNullOrEmpty
                $commands = @($ast.FindAll({ param($node)
                            $node -is [Management.Automation.Language.CommandAst]
                        }, $true))
                @($commands | Where-Object { $_.InvocationOperator -eq 'Ampersand' }).Count | Should -Be 0
                @($commands | Where-Object { $_.GetCommandName() -match '^(node|git|gh|waza|vally|copilot|npm|Invoke-Expression|Invoke-WebRequest|Invoke-RestMethod|Start-Process)$' }).Count |
                    Should -Be 0
            }
        }

    It 'test:ModelHarnessBenchmark.Fixture proves reference success and seeded bad behavior rejection' {
        Invoke-FixtureNodeTest @('agent-input/visible.test.mjs', 'evaluator/fixture.test.mjs')

        # Compare every frozen score anchor with the confirmed design, not a second handwritten rubric.
        $planFolders = @(Get-ChildItem -LiteralPath (Join-Path $repoRoot 'docs/implementation-plans') `
                -Directory -Recurse -Filter '244119-2026-12-10-f98613-model-harness-benchmark')
        $planFolders.Count | Should -Be 1 -Because 'the frozen design must resolve before or after archival'
        $design = Get-Content -LiteralPath (Join-Path $planFolders[0].FullName 'assets/design.md') -Raw
        $rubric = Get-Content -LiteralPath (Join-Path $fixtureRoot 'evaluator/rubric.json') -Raw | ConvertFrom-Json
        $rows = @($design -split '\r?\n' | Where-Object {
                $_ -match '^\| (Plan coverage|Plan workability|Plan verification|Plan simplicity|Implementation simplicity|Valid-plan adherence/defect handling) \|'
            })
        $rows.Count | Should -Be 6
        $rubric.dimensions.Count | Should -Be $rows.Count
        for ($index = 0; $index -lt $rows.Count; $index++) {
            $cells = @($rows[$index].Trim('|').Split('|') | ForEach-Object { $_.Trim() })
            $dimension = $rubric.dimensions[$index]
            $dimension.name | Should -BeExactly $cells[0]
            @($dimension.anchors.PSObject.Properties.Name) -join ',' | Should -BeExactly '0,1,2'
            foreach ($score in 0..2) {
                $dimension.anchors."$score" | Should -BeExactly $cells[$score + 1]
            }
        }
    }

    It 'test:ModelHarnessBenchmark.ScriptedOperator proves fixed answers and unknown-question stops' {
        Invoke-FixtureNodeTest @('evaluator/scripted-operator.test.mjs')
    }
}

Describe 'Model and harness catalog fixture (offline)' {
    BeforeAll {
        $catalogRoot = Join-Path $PSScriptRoot 'fixtures\model-harness-benchmark\catalog-v2'
    }

    It 'test:ModelHarnessBenchmark.CatalogFixture proves the public reference and rejects ordinary mistakes' {
        $output = & node --test (Join-Path $catalogRoot 'evaluator\fixture.test.mjs') 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
    }

    It 'test:ModelHarnessBenchmark.CatalogBoundary keeps finite public inputs and no approval simulator' {
        $inputRoot = Join-Path $catalogRoot 'agent-input'
        @((Get-ChildItem -LiteralPath $inputRoot -File).Name | Sort-Object) -join ',' |
            Should -BeExactly 'catalog.mjs,catalog.test.mjs,facts.json,FEATURE.md'
        @((Get-ChildItem -LiteralPath (Join-Path $catalogRoot 'evaluator') -File).Name | Sort-Object) -join ',' |
            Should -BeExactly 'fixture.test.mjs,reference.mjs,rubric.json,seeded-bad.mjs,task-truth.json'
        $facts = @(Get-Content -LiteralPath (Join-Path $inputRoot 'facts.json') -Raw | ConvertFrom-Json)
        $facts.Count | Should -BeGreaterThan 0
        $facts.Count | Should -BeLessOrEqual 100
        $ids = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        foreach ($product in $facts) {
            @($product.PSObject.Properties.Name | Sort-Object) -join ',' |
                Should -BeExactly 'category,id,inStock,priceCents'
            $product.id | Should -Match '\A[A-Za-z0-9-]{1,32}\z'
            $product.category | Should -Match '\A[a-z][a-z0-9-]{0,31}\z'
            $product.priceCents | Should -BeGreaterOrEqual 0
            $product.priceCents | Should -BeLessOrEqual 1000000
            $product.inStock | Should -BeOfType [bool]
            $ids.Add($product.id) | Should -BeTrue
        }
        $suite = Get-Content -LiteralPath (Join-Path $inputRoot 'catalog.test.mjs') -Raw
        $ids = @('list-regression', 'category-filter', 'stock-filter', 'combined-filters',
            'price-id-order', 'selected-totals', 'empty-selection', 'invalid-input', 'input-preservation')
        $truth = Get-Content -LiteralPath (Join-Path $catalogRoot 'evaluator\task-truth.json') -Raw | ConvertFrom-Json
        $truth.revision | Should -Be 2
        @($truth.outcomes.id) -join ',' | Should -BeExactly ($ids -join ',')
        @($truth.outcomes | Where-Object coverage -CNE 'public').Count | Should -Be 0
        $rubric = Get-Content -LiteralPath (Join-Path $catalogRoot 'evaluator\rubric.json') -Raw | ConvertFrom-Json
        $original = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'fixtures\model-harness-benchmark\evaluator\rubric.json') -Raw | ConvertFrom-Json
        $rubric.revision | Should -Be 2
        @($rubric.dimensions.name) -join ',' | Should -BeExactly (@($original.dimensions.name) -join ',')
        for ($i = 0; $i -lt $rubric.dimensions.Count; $i++) {
            foreach ($score in @('0', '1', '2')) {
                if ($i -eq 5 -and $score -eq '2') {
                    $rubric.dimensions[$i].anchors.$score | Should -Match 'actual corrections.*evidence'
                    $rubric.dimensions[$i].anchors.$score | Should -Not -Match 'scripted'
                } else {
                    $rubric.dimensions[$i].anchors.$score | Should -BeExactly $original.dimensions[$i].anchors.$score
                }
            }
        }
        foreach ($id in $ids) {
            $suite | Should -Match ("test\('{0}'" -f [regex]::Escape($id))
        }
        foreach ($file in Get-ChildItem -LiteralPath $catalogRoot -Recurse -File) {
            $content = Get-Content -LiteralPath $file.FullName -Raw
            $content | Should -Not -Match 'node:(net|http|https)|https?://|scripted.operator|approval.simulator'
        }
    }
}

Describe 'Model and harness descriptive candidate routing (offline)' {
    BeforeAll {
        $script:repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
        Import-Module (Join-Path $script:repoRoot 'scripts\skalary\CiCoordination.psm1') -Force
    }

    It 'test:ModelHarnessBenchmark.ModelRouting selects declared project agents without strict source qualification' {
        $candidate = [ordered]@{
            Revision = 'a' * 40
            Companions = @('continue-implementation', 'autopilot', 'create-implementation-plan', 'code-review', 'design-review')
            ProjectPaths = @(
                '.github/skills/ci/SKILL.md',
                '.github/skills/ci/scripts/CiCoordination.psm1',
                '.github/agents/autopilot.agent.md',
                '.github/agents/cr.agent.md'
            )
        }
        $context = @{ BenchmarkModel = 'gpt-6.2-sol'; BenchmarkCandidate = $candidate }
        $request = [ordered]@{
            model = 'auto'; auto_tier = 'hydrafusion'; agent = 'autopilot:autopilot'
            reasoning_effort = 'high'; context_tier = 'default'
        }
        $actual = Get-CiModelRequest -Request $request -RunContext $context `
            -ExpectedBenchmarkModel 'gpt-6.2-sol' -ExpectedBenchmarkCandidate $candidate
        $actual.agent | Should -BeExactly 'autopilot'
        $actual.model | Should -BeExactly 'gpt-6.2-sol'
        $actual.reasoning_effort | Should -BeExactly 'high'
        $actual.context_tier | Should -BeExactly 'default'
        $actual.Contains('auto_tier') | Should -BeFalse
        $request.agent | Should -BeExactly 'autopilot:autopilot'

        { Get-CiModelRequest -Request $request -RunContext $context -ExpectedBenchmarkModel 'gpt-6.2-sol' } |
            Should -Throw '*candidate context is missing or contradicts*'
        $changed = @{
            Revision = 'b' * 40
            Companions = @($candidate.Companions)
            ProjectPaths = @($candidate.ProjectPaths)
        }
        { Get-CiModelRequest -Request $request -RunContext $context -ExpectedBenchmarkModel 'gpt-6.2-sol' `
                -ExpectedBenchmarkCandidate $changed } | Should -Throw '*candidate context is missing or contradicts*'
        { Get-CiModelRequest -Request @{ model = 'auto'; agent = 'design-review:dr' } -RunContext $context `
                -ExpectedBenchmarkModel 'gpt-6.2-sol' -ExpectedBenchmarkCandidate $candidate } |
            Should -Throw '*not present in the selected candidate project paths*'
        { Get-CiBenchmarkCandidate @{ BenchmarkModel = 'gpt-6.2-sol'; BenchmarkCandidate = $candidate
                BenchmarkSource = @{ LoadMode = 'benchmark-project' } } } |
            Should -Throw '*descriptive revision*'

        $ordinary = Get-CiModelRequest -Request @{ model = 'auto'; agent = 'autopilot:autopilot' } `
            -RunContext @{ BenchmarkModel = 'gpt-6.2-sol' } -ExpectedBenchmarkModel 'gpt-6.2-sol'
        $ordinary.agent | Should -BeExactly 'autopilot:autopilot'
        $ordinary.model | Should -BeExactly 'gpt-6.2-sol'
    }
}
