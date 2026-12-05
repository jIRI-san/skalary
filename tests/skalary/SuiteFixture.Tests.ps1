#requires -Version 7.0

Describe 'private review fixture copies' {
    It 'copies Git metadata and isolates each case without reusing an existing root' {
        Import-Module (Join-Path $PSScriptRoot '..\SuiteFixture.psm1') -Force
        $template = Join-Path $TestDrive 'template'
        git init --quiet $template
        $LASTEXITCODE | Should -Be 0
        Set-Content (Join-Path $template 'sample') original
        $first = Join-Path $TestDrive 'first'
        $second = Join-Path $TestDrive 'second'
        Copy-SkalaryFixtureTree $template $first
        Set-Content (Join-Path $first 'sample') changed
        Copy-SkalaryFixtureTree $template $second
        git -C $second rev-parse --is-inside-work-tree | Should -BeExactly true
        (Get-Content (Join-Path $second 'sample')) | Should -BeExactly original
        { Copy-SkalaryFixtureTree $template $first } | Should -Throw '*existing fixture root*'
    }
}
