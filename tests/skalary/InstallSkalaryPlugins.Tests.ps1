#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'installing all Skalary plugins' {
    BeforeAll {
        $script:installer = Join-Path (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path 'Install-SkalaryPlugins.ps1'

        function global:copilot {
            $fixture = Get-Variable -Name SkalaryTestCopilot -Scope Global -ValueOnly
            $command = $args -join ' '
            $fixture.Calls.Add($command)
            if ($command -eq $fixture.Failure) {
                $global:LASTEXITCODE = 17
                return
            }
            $global:LASTEXITCODE = 0
            if ($fixture.Replies.ContainsKey($command)) {
                return $fixture.Replies[$command]
            }
        }
    }

    BeforeEach {
        $script:fixture = @{
            Calls = [System.Collections.Generic.List[string]]::new()
            Failure = ''
            Replies = @{
                'plugin marketplace list --json' = '[]'
                'plugin marketplace browse skalary --json' = '[{"name":"alpha","marketplace":"skalary"},{"name":"beta","marketplace":"skalary"}]'
                'plugin list --json' = '[]'
            }
        }
        Set-Variable -Name SkalaryTestCopilot -Scope Global -Value $script:fixture
    }

    AfterAll {
        Remove-Item Function:\global:copilot
        Remove-Variable -Name SkalaryTestCopilot -Scope Global -ErrorAction SilentlyContinue
    }

    It 'registers the marketplace and installs every listed plugin' {
        & $script:installer
        @($script:fixture.Calls) | Should -Be @(
            'plugin marketplace list --json'
            'plugin marketplace add jIRI-san/skalary'
            'plugin marketplace update skalary'
            'plugin marketplace browse skalary --json'
            'plugin list --json'
            'plugin install alpha@skalary'
            'plugin install beta@skalary'
        )
    }

    It 'keeps already-installed and disabled plugins unchanged' {
        $script:fixture.Replies['plugin marketplace list --json'] = '[{"name":"skalary","source":"GitHub: jIRI-san/skalary"}]'
        $script:fixture.Replies['plugin list --json'] = '[{"name":"alpha","marketplace":"skalary","source":"installed","enabled":false},{"name":"beta","marketplace":"other","source":"installed","enabled":true}]'

        & $script:installer
        $script:fixture.Calls | Should -Contain 'plugin marketplace update skalary'
        $script:fixture.Calls | Should -Contain 'plugin install beta@skalary'
        $script:fixture.Calls | Should -Not -Contain 'plugin marketplace add jIRI-san/skalary'
        $script:fixture.Calls | Should -Not -Contain 'plugin install alpha@skalary'
        $script:fixture.Calls | Should -Not -Contain 'plugin enable alpha@skalary'
        $script:fixture.Calls | Should -Not -Contain 'plugin update alpha@skalary'
    }

    It 'stops when an install fails, without attempting later plugins' {
        $script:fixture.Failure = 'plugin install alpha@skalary'
        { & $script:installer } | Should -Throw '*Could not install alpha@skalary (exit code 17)*'
        $script:fixture.Calls | Should -Not -Contain 'plugin install beta@skalary'
    }

    It 'resumes after a partial installation without reinstalling successful plugins' {
        $script:fixture.Failure = 'plugin install beta@skalary'
        { & $script:installer } | Should -Throw '*Could not install beta@skalary (exit code 17)*'
        $script:fixture.Calls | Should -Contain 'plugin install alpha@skalary'

        $script:fixture.Calls.Clear()
        $script:fixture.Failure = ''
        $script:fixture.Replies['plugin marketplace list --json'] = '[{"name":"skalary","source":"GitHub: jIRI-san/skalary"}]'
        $script:fixture.Replies['plugin list --json'] = '[{"name":"alpha","marketplace":"skalary","source":"installed"}]'
        & $script:installer
        $script:fixture.Calls | Should -Not -Contain 'plugin install alpha@skalary'
        $script:fixture.Calls | Should -Contain 'plugin install beta@skalary'
    }

    It 'refuses a conflicting marketplace and an empty catalog' {
        $script:fixture.Replies['plugin marketplace list --json'] = '[{"name":"skalary","source":"GitHub: other/repository"}]'
        { & $script:installer } | Should -Throw "*does not identify GitHub: jIRI-san/skalary*"
        $script:fixture.Calls | Should -Not -Contain 'plugin marketplace update skalary'

        $script:fixture.Replies['plugin marketplace list --json'] = '[{"name":"skalary","source":"GitHub: jIRI-san/skalary"}]'
        $script:fixture.Replies['plugin marketplace browse skalary --json'] = '[]'
        { & $script:installer } | Should -Throw '*returned no plugins*'
        $script:fixture.Calls | Should -Not -Contain 'plugin install alpha@skalary'
    }

    It 'refuses a malformed catalog before installing anything' {
        $script:fixture.Replies['plugin marketplace browse skalary --json'] = '[{"name":"alpha","marketplace":"other"},{"name":"beta","marketplace":"skalary"}]'
        { & $script:installer } | Should -Throw '*invalid plugin entry*'
        $script:fixture.Calls | Should -Not -Contain 'plugin install alpha@skalary'
        $script:fixture.Calls | Should -Not -Contain 'plugin install beta@skalary'
    }

    It 'stops when marketplace enumeration fails' {
        $script:fixture.Failure = 'plugin marketplace list --json'
        { & $script:installer } | Should -Throw '*failed with exit code 17*'
        $script:fixture.Calls | Should -Not -Contain 'plugin marketplace add jIRI-san/skalary'
    }
}
