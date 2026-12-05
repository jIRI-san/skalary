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
        (Get-Content (Join-Path $skill 'SKILL.md') -Raw) | Should -Match 'check recent runs for a named trusted consumer'
        $advice = Get-Content (Join-Path $skill 'assets\terminal-feedback.md') -Raw
        $advice | Should -Match 'Get-RecentRunAdvice\.ps1'
        $advice | Should -Not -Match '/(?:si|pfb)\b'
        foreach ($helper in @('Get-RecentRunAdvice.ps1', 'TerminalFeedback.psm1')) {
            Test-Path (Join-Path $skill "scripts\$helper") -PathType Leaf | Should -BeTrue
        }
    }
}
