#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'native plugin consumer resource helpers' {
    BeforeAll {
        $script:nativeRoot = Join-Path $TestDrive 'native-resources'
        $repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        $script:nativeNames = @(
            Get-ChildItem (Join-Path $repo 'plugins') -Directory |
                Where-Object Name -CNE 'plugin-manager' | Select-Object -ExpandProperty Name
        )
        foreach ($name in $script:nativeNames) {
            $source = Join-Path $repo "plugins\$name"
            $target = Join-Path $script:nativeRoot $name
            New-Item -ItemType Directory -Path $target -Force | Out-Null
            $manifest = Get-Content (Join-Path $source 'plugin.json') -Raw | ConvertFrom-Json
            Copy-Item -LiteralPath (Join-Path $source 'plugin.json') -Destination $target
            foreach ($file in $manifest.files) {
                $destination = Join-Path $target $file.src
                New-Item -ItemType Directory -Path (Split-Path $destination -Parent) -Force | Out-Null
                Copy-Item -LiteralPath (Join-Path $source $file.src) -Destination $destination -Force
            }
        }
        $script:nativePlanner = Join-Path $script:nativeRoot 'create-implementation-plan\skills\cep\scripts\New-Plan.ps1'
        $script:nativeTemplate = Join-Path $script:nativeRoot 'create-implementation-plan\skills\cip\assets\plan-template.md'
        $script:publisher = Join-Path $TestDrive 'publisher'
        New-Item -ItemType Directory -Path (Join-Path $script:publisher 'plugins') -Force | Out-Null
        Copy-Item -Path (Join-Path $script:nativeRoot '*') -Destination (Join-Path $script:publisher 'plugins') -Recurse
        New-Item -ItemType Directory -Path (Join-Path $script:publisher '.github\plugin') -Force | Out-Null
        Copy-Item (Join-Path $repo '.github\plugin\marketplace.json') (Join-Path $script:publisher '.github\plugin\marketplace.json')
        git -C $script:publisher init -q
        git -C $script:publisher config core.autocrlf false
        git -C $script:publisher add -- plugins .github/plugin/marketplace.json
        git -C $script:publisher -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm native-source
        if ($LASTEXITCODE -ne 0) { throw 'Native publisher fixture commit failed.' }
        $script:nativeRevision = git -C $script:publisher rev-parse HEAD
        Import-Module (Join-Path $script:nativeRoot 'autopilot\scripts\NativePluginSource.psm1') -Force
    }

    It 'test:NativePlugins.CleanConsumer executes admitted native helpers and Podman COPY sources independently of the publisher and consumer' {
        $source = New-NativePluginSource -Publisher $script:publisher -Revision $script:nativeRevision -Companions $script:nativeNames `
            -LauncherPath (Join-Path $script:nativeRoot 'autopilot\scripts\launch.ps1')
        $consumer = Join-Path $TestDrive 'native-complete-consumer'
        New-Item -ItemType Directory -Path $consumer | Out-Null
        git -C $consumer init -q
        $hiddenPublisher = "$script:publisher-hidden"
        Move-Item -LiteralPath $script:publisher -Destination $hiddenPublisher
        Push-Location $consumer
        try {
            $plugins = Join-Path $source.Root 'plugins'
            (Get-Item (Join-Path $plugins 'create-implementation-plan\skills\cip\assets\plan-template.md')).IsReadOnly |
                Should -BeTrue -Because 'native resources must remain separate from writable consumer state'
            $planner = Join-Path $plugins 'create-implementation-plan\skills\cep\scripts\New-Plan.ps1'
            $created = & $planner -Title 'Native gate' -Slug native-gate -PlanId abc127 -RepoRoot $consumer
            $marker = '<!-- planning-confirmed: sha256:' + ('a' * 64) + ' -->'
            Set-Content $created.PlanFile "$marker`n$(Get-Content $created.PlanFile -Raw)"
            git -C $consumer add -- docs/implementation-plans
            git -C $consumer -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm confirmed
            foreach ($relative in @(
                    'continue-implementation\skills\ci', 'autopilot\skills\autopilot',
                    'code-review\skills\cr', 'design-review\skills\dr'
                )) {
                Import-Module (Join-Path $plugins "$relative\scripts\DirectWorkflow.psm1") -Force -DisableNameChecking
                (Test-PlanCriteriaBaseline -RepoRoot $consumer -PlanReference abc127).Status | Should -BeExactly ready
            }
            Import-Module (Join-Path $plugins 'continue-implementation\skills\ci\scripts\TerminalFeedback.psm1') `
                -Force -DisableNameChecking
            $scope = Join-Path $plugins 'code-review\agents\scripts\Get-ReviewScope.ps1'
            @(& $scope -Mode paths -Paths docs -RepoRoot $consumer).Count | Should -BeGreaterThan 0
            $factory = Join-Path $plugins 'factory-loop\skills\factory-loop\scripts'
            $preview = & (Join-Path $factory 'Setup-FactoryLoop.ps1') -Action preview -RepoRoot $consumer | ConvertFrom-Json
            @($preview.files).Count | Should -Be 3
            & (Join-Path $factory 'Setup-FactoryLoop.ps1') -Action apply -RepoRoot $consumer -ExpectedDigest $preview.digest | Out-Null
            Import-Module (Join-Path $factory 'FactoryLoop.Runtime.psm1') -Force -PassThru -DisableNameChecking |
                ForEach-Object {
                    (& $_ { param($root) Get-FactoryLoopCriteriaBaseline -RepoRoot $root -PlanReference abc127 } $consumer).Status |
                        Should -BeExactly ready
                }
            $autopilot = Join-Path $plugins 'autopilot'
            $reader = Join-Path $plugins 'skalary-config\skills\skalary-config\scripts\Read-SkalaryConfig.ps1'
            $state = & $reader -Action preview -Category autopilot -RepoRoot $consumer -AutopilotRoot $autopilot | ConvertFrom-Json
            $state.SourceDigest | Should -Match '^[a-f0-9]{64}$'
            foreach ($line in Get-Content (Join-Path $autopilot 'devcontainer\Dockerfile')) {
                if ($line -notmatch '^COPY (.+) \S+$') { continue }
                foreach ($relative in $Matches[1] -split ' ') {
                    Test-Path -LiteralPath (Join-Path $source.Root $relative) | Should -BeTrue -Because "Podman must transport $relative from the admitted source"
                }
            }
            $entry = Get-Content (Join-Path $autopilot 'scripts\container-entrypoint.sh') -Raw
            $entry | Should -Match '"\$\{NATIVE_PLUGIN_ARGS\[@\]\}"'
            Test-Path (Join-Path $consumer '.github') | Should -BeFalse
            Test-Path (Join-Path $consumer 'plugins') | Should -BeFalse
            Test-Path (Join-Path $consumer 'scripts\skalary') | Should -BeFalse
        }
        finally {
            Pop-Location
            Move-Item -LiteralPath $hiddenPublisher -Destination $script:publisher
            Remove-Item -LiteralPath $source.Root -Recurse -Force
        }
    }

    It 'test:NativePlugins.LaunchFolder checks the declared plan against its literal active folder before transport' {
        $consumer = Join-Path $TestDrive 'launch-folder-consumer'
        New-Item -ItemType Directory $consumer | Out-Null
        git -C $consumer init -q
        $plan = & $script:nativePlanner -Title 'Pilot' -Slug 'pilot' -PlanId abc127 -RepoRoot $consumer
        $planDir = Split-Path $plan.PlanFile
        Import-Module (Join-Path $script:nativeRoot 'continue-implementation\skills\ci\scripts\PlanState.psm1') -DisableNameChecking
        $digest = Get-PlanningContextDigest -PlanDir $planDir
        $text = (Get-Content $plan.PlanFile -Raw).Replace('planning-confirmed: pending', "planning-confirmed: sha256:$digest")
        Set-Content $plan.PlanFile $text -NoNewline
        git -C $consumer add -- docs/implementation-plans
        git -C $consumer -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm 'Fixture plan baseline'
        if ($LASTEXITCODE) { throw 'Fixture plan commit failed.' }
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

    It 'test:NativePlugins.CleanConsumer.SourceRefusal rejects missing companions, invalid revisions and native payload gaps' {
        $set = @($script:nativeNames | Where-Object { $_ -cne 'design-review' })
        { New-NativePluginSource -Publisher $script:publisher -Revision $script:nativeRevision -Companions $set } |
            Should -Throw "*Missing native companion 'design-review'*"
        { New-NativePluginSource -Publisher $script:publisher -Revision ('f' * 40) -Companions $script:nativeNames } |
            Should -Throw '*does not contain approved revision*'
        $refusal = & pwsh -NoProfile -File (Join-Path $script:nativeRoot 'autopilot\scripts\launch.ps1') `
            -PlanSlug native-refusal -Mode next-phase -NativePublisher $script:publisher -NativeRevision ('f' * 40) `
            -NativeCompanions ($script:nativeNames -join ',') 2>&1
        $LASTEXITCODE | Should -Be 42
        $refusal -join "`n" | Should -Match 'Native source admission failed:'
        $wrongLauncher = Join-Path $TestDrive 'wrong-launcher.ps1'
        Set-Content $wrongLauncher '# wrong installed revision'
        { New-NativePluginSource -Publisher $script:publisher -Revision $script:nativeRevision -Companions $script:nativeNames -LauncherPath $wrongLauncher } |
            Should -Throw '*Native launcher does not match the approved publisher revision*'
        $helper = Join-Path $script:publisher 'plugins\code-review\agents\scripts\Get-ReviewScope.ps1'
        $bytes = [System.IO.File]::ReadAllBytes($helper)
        try {
            Remove-Item -LiteralPath $helper
            git -C $script:publisher add -- plugins/code-review/agents/scripts/Get-ReviewScope.ps1
            git -C $script:publisher -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm missing-helper
            $badRevision = git -C $script:publisher rev-parse HEAD
            { New-NativePluginSource -Publisher $script:publisher -Revision $badRevision -Companions $script:nativeNames } |
                Should -Throw '*Missing or linked native resource*Get-ReviewScope.ps1*'
        }
        finally {
            [System.IO.File]::WriteAllBytes($helper, $bytes)
        }
    }

    It 'test:NativePlugins.CleanConsumer.ChangedRevision transports the approved revision rather than dirty publisher or earlier staged bytes' {
        $template = Join-Path $script:publisher 'plugins\create-implementation-plan\skills\cip\assets\plan-template.md'
        Add-Content -LiteralPath $template -Value '<!-- native-source-revision: second -->'
        git -C $script:publisher add -- plugins
        git -C $script:publisher -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm second-revision
        $revision = git -C $script:publisher rev-parse HEAD
        Add-Content -LiteralPath $template -Value '<!-- native-source-revision: unapproved -->'
        $old = New-NativePluginSource -Publisher $script:publisher -Revision $script:nativeRevision -Companions $script:nativeNames
        $current = New-NativePluginSource -Publisher $script:publisher -Revision $revision -Companions $script:nativeNames
        try {
            $relative = 'plugins\create-implementation-plan\skills\cip\assets\plan-template.md'
            Get-Content (Join-Path $old.Root $relative) -Raw | Should -Not -Match 'native-source-revision:'
            Get-Content (Join-Path $current.Root $relative) -Raw | Should -Match 'native-source-revision: second'
            Get-Content (Join-Path $current.Root $relative) -Raw | Should -Not -Match 'native-source-revision: unapproved'
            $current.Revision | Should -BeExactly $revision
        }
        finally {
            Remove-Item -LiteralPath $old.Root, $current.Root -Recurse -Force
        }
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
            $marker = '<!-- planning-confirmed: sha256:' + ('a' * 64) + ' -->'
            $content = Get-Content -LiteralPath $planFile -Raw
            Set-Content -LiteralPath $planFile -Value "$marker`n$content"
            & git -C $consumer add -- docs/implementation-plans
            & git -C $consumer -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm confirmed
            $LASTEXITCODE | Should -Be 0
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

Describe 'foreign consumer plugin installation' {
    BeforeAll {
        $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        Import-Module (Join-Path $PSScriptRoot '..' 'ConsumerInstallFixture.psm1') -Force -DisableNameChecking
        $script:fixture = New-ConsumerInstallFixture -SourceRepoRoot $script:repoRoot
    }

    AfterAll {
        Remove-ConsumerInstallFixture -Fixture $script:fixture
    }

    It 'test:ConsumerInstall.ForeignFixtureInventory installs the manifest inventory with hashes, dependencies, and confinement intact' {
        $manifestNames = @(
            Get-ChildItem -LiteralPath (Join-Path $script:repoRoot 'plugins') -Recurse -File -Filter 'plugin.json' |
                ForEach-Object {
                    [string](Get-Content -LiteralPath $_.FullName -Raw | ConvertFrom-Json).name
                } |
                Sort-Object
        )
        @($script:fixture.Catalog.PluginNames | Sort-Object) | Should -Be $manifestNames
        @($script:fixture.InstallResults.Plugin | Sort-Object) | Should -Be $manifestNames
        @(
            $script:fixture.InstallResults |
                Where-Object { @($_.NewReceiptNames).Count -gt 1 }
            ).Count | Should -BeGreaterThan 0 -Because (
                'a dependent must run before its dependencies and prove production transitive installation'
            )

        $clean = Test-ConsumerInstallInventory -Fixture $script:fixture
        $clean.IsClean | Should -BeTrue -Because (
            'the production-installed fixture must exactly match active manifests: ' +
            ($clean | ConvertTo-Json -Depth 10 -Compress)
        )
        foreach ($poisonRelativePath in $script:fixture.PoisonRelativePaths) {
            $poisonPath = Join-Path $script:fixture.Root (
                $poisonRelativePath -replace '/', [System.IO.Path]::DirectorySeparatorChar
            )
            [System.IO.File]::ReadAllText($poisonPath) | Should -BeExactly 'SKALARY_SOURCE_PATH_POISON'
        }
        @(Get-ChildItem -LiteralPath (Join-Path $script:fixture.Root 'plugins') -Recurse -File -Filter 'plugin.json') |
            Should -BeNullOrEmpty -Because 'a foreign consumer must not receive source manifests or source wildcards'

        $installedFile = @($script:fixture.Catalog.Files | Where-Object { [bool]$_.Install })[0]
        $installedPath = Join-Path (Join-Path $script:fixture.Root '.github') (
            ([string]$installedFile.Dest) -replace '/', [System.IO.Path]::DirectorySeparatorChar
        )
        $originalBytes = [System.IO.File]::ReadAllBytes($installedPath)

        Remove-Item -LiteralPath $installedPath -Force
        $missing = Test-ConsumerInstallInventory -Fixture $script:fixture
        $missing.Missing | Should -Contain ([string]$installedFile.Dest)
        [System.IO.File]::WriteAllBytes($installedPath, $originalBytes)

        $extraPath = Join-Path $script:fixture.Root '.github/consumer-install-extra.txt'
        Set-Content -LiteralPath $extraPath -Value 'extra' -NoNewline -Encoding utf8NoBOM
        $extra = Test-ConsumerInstallInventory -Fixture $script:fixture
        $extra.Extra | Should -Contain 'consumer-install-extra.txt'
        Remove-Item -LiteralPath $extraPath -Force

        Set-Content -LiteralPath $installedPath -Value 'hash mismatch' -NoNewline -Encoding utf8NoBOM
        $hashMismatch = Test-ConsumerInstallInventory -Fixture $script:fixture
        $hashMismatch.HashMismatched | Should -Contain ([string]$installedFile.Dest)
        [System.IO.File]::WriteAllBytes($installedPath, $originalBytes)

        $escapedFiles = @(
            foreach ($file in @($script:fixture.Catalog.Files)) {
                if ($file -eq $installedFile) {
                    [pscustomobject]@{
                        Plugin = [string]$file.Plugin
                        Src = [string]$file.Src
                        Dest = '../consumer-install-escape.txt'
                        Sha256 = [string]$file.Sha256
                        Install = [bool]$file.Install
                        SourcePath = [string]$file.SourcePath
                    }
                }
                else {
                    $file
                }
            }
        )
        $escapedCatalog = [pscustomobject]@{
            SourceRepoRoot = $script:fixture.Catalog.SourceRepoRoot
            Plugins = $script:fixture.Catalog.Plugins
            Files = $escapedFiles
            PluginNames = $script:fixture.Catalog.PluginNames
        }
        $escaping = Test-ConsumerInstallInventory -Fixture $script:fixture -Catalog $escapedCatalog
        $escaping.Escaping | Should -Contain "$($installedFile.Plugin):../consumer-install-escape.txt"
        Test-Path -LiteralPath (Join-Path $script:fixture.Root 'consumer-install-escape.txt') |
            Should -BeFalse

        $staleRegistry = ($script:fixture.Registry | ConvertTo-Json -Depth 100) |
            ConvertFrom-Json -Depth 100
        $registryPlugin = @(
            $staleRegistry.plugins |
                Where-Object { [string]$_.name -eq [string]$installedFile.Plugin }
        )[0]
        $registryMapping = @(
            $registryPlugin.files |
                Where-Object {
                    [string]$_.src -eq [string]$installedFile.Src -and
                    [string]$_.dest -eq [string]$installedFile.Dest
                }
        )[0]
        $registryMapping.dest = "stale/$([System.IO.Path]::GetFileName([string]$installedFile.Dest))"
        $stale = Test-ConsumerInstallInventory -Fixture $script:fixture -Registry $staleRegistry
        $stale.StaleMappings.Count | Should -BeGreaterThan 0

        $duplicateRegistry = ($script:fixture.Registry | ConvertTo-Json -Depth 100) |
            ConvertFrom-Json -Depth 100
        $duplicateRegistryPlugin = @(
            $duplicateRegistry.plugins |
                Where-Object { [string]$_.name -eq [string]$installedFile.Plugin }
        )[0]
        $duplicateRegistryPlugin.files = @($duplicateRegistryPlugin.files) + @(
            $duplicateRegistryPlugin.files[0]
        )
        $duplicateMapping = Test-ConsumerInstallInventory `
            -Fixture $script:fixture `
            -Registry $duplicateRegistry
        $duplicateMapping.StaleMappings -join "`n" | Should -Match 'duplicate mapping'

        $receiptPath = Get-ChildItem -LiteralPath (
            Join-Path $script:fixture.Root '.github/.skalary/receipts'
        ) -File -Filter '*.json' | Select-Object -First 1
        $misnamedReceiptPath = Join-Path $receiptPath.DirectoryName "misnamed-$($receiptPath.Name)"
        Move-Item -LiteralPath $receiptPath.FullName -Destination $misnamedReceiptPath
        $misnamedReceipt = Test-ConsumerInstallInventory -Fixture $script:fixture
        $misnamedReceipt.ReceiptMismatches -join "`n" |
            Should -Match ([regex]::Escape("receipt file 'misnamed-$($receiptPath.Name)'"))
        Move-Item -LiteralPath $misnamedReceiptPath -Destination $receiptPath.FullName

        $receiptBytes = [System.IO.File]::ReadAllBytes($receiptPath.FullName)
        $legacyReceipt = [System.IO.File]::ReadAllText($receiptPath.FullName) |
            ConvertFrom-Json -Depth 100
        $legacyReceipt | Add-Member -NotePropertyName files -NotePropertyValue @()
        Set-Content -LiteralPath $receiptPath.FullName -Value (
            ($legacyReceipt | ConvertTo-Json -Depth 100) + "`n"
        ) -Encoding utf8NoBOM
        $duplicateReceiptResult = Test-ConsumerInstallInventory -Fixture $script:fixture
        $duplicateReceiptResult.ReceiptMismatches -join "`n" | Should -Match 'minimal receipt shape'
        [System.IO.File]::WriteAllBytes($receiptPath.FullName, $receiptBytes)

        $caseVariantGithub = Join-Path $script:fixture.Root '.GITHUB'
        if (-not (Test-Path -LiteralPath $caseVariantGithub)) {
            [void](New-Item -ItemType Directory -Path $caseVariantGithub)
            $caseVariantWrite = Join-Path $caseVariantGithub 'outside-write.txt'
            Set-Content -LiteralPath $caseVariantWrite -Value 'outside' -NoNewline -Encoding utf8NoBOM
            $caseVariantResult = Test-ConsumerInstallInventory -Fixture $script:fixture
            $caseVariantResult.OutsideWrites | Should -Contain '.GITHUB/outside-write.txt'
            Remove-Item -LiteralPath $caseVariantGithub -Recurse -Force
        }

        (Test-ConsumerInstallInventory -Fixture $script:fixture).IsClean |
            Should -BeTrue -Because 'negative probes must restore the shared foreign fixture'
    }

}

Describe 'focused app CI consumer installation' {
    It 'test:AppCi.ConsumerMigration installs current app and retained runtime payloads together' {
        $repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        $source = Join-Path $TestDrive 'source'
        $consumer = Join-Path $TestDrive 'consumer'
        New-Item -ItemType Directory -Path $source, $consumer | Out-Null
        foreach ($path in @('plugins', 'registry.json', '.gitattributes')) {
            Copy-Item -LiteralPath (Join-Path $repo $path) -Destination $source -Recurse
        }
        & git -C $source init -q
        & git -C $source -c user.name=Fixture -c user.email=fixture@example.invalid add .
        & git -C $source -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm snapshot
        $LASTEXITCODE | Should -Be 0
        & git -C $consumer init -q
        & (Join-Path $repo 'scripts\skalary\Install-Plugin.ps1') `
            -Name continue-implementation -RepoRoot $consumer -Source $source -Ref HEAD | Out-Null
        $receipts = @(Get-ChildItem (Join-Path $consumer '.github\.skalary\receipts') -File |
            ForEach-Object { $_.BaseName })
        $receipts.Count | Should -Be 5
        $registry = Get-Content (Join-Path $source 'registry.json') -Raw | ConvertFrom-Json
        foreach ($plugin in @($registry.plugins | Where-Object { $_.name -in $receipts })) {
            foreach ($file in $plugin.files) {
                $installed = Join-Path $consumer (Join-Path '.github' $file.dest)
                (Get-FileHash -LiteralPath $installed -Algorithm SHA256).Hash.ToLowerInvariant() |
                    Should -Be $file.sha256
            }
        }
        foreach ($path in @(
            'skills\ci\assets\app-coordinator.md',
            'skills\ci\scripts\Test-AppCiWorkerResult.ps1',
            'skills\autopilot\scripts\launch-host.ps1',
            'skills\autopilot\scripts\launch-container.ps1',
            'skills\autopilot\scripts\launch-sandbox.ps1',
            'skills\autopilot\scripts\Invoke-EpicAutopilot.ps1',
            'skills\autopilot\scripts\Get-PhaseExecutionState.ps1',
            'skills\autopilot\scripts\Record-AiCreditUsage.ps1'
        )) {
            Test-Path (Join-Path $consumer ".github\$path") | Should -BeTrue
        }
    }
}
