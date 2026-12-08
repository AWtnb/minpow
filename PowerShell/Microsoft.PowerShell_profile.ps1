$progressPreference = "silentlyContinue"

if (-not $script:InitialOutputEncoding) {
    $script:InitialOutputEncoding = [System.Console]::OutputEncoding
}

$script:IsWindowsPowerShell = (Get-Module PSReadLine).Version -lt [version]"2.1.0"
if ($script:IsWindowsPowerShell) {
    [System.Console]::OutputEncoding = [System.Text.Encoding]::GetEncoding("utf-8")

    Write-Host "Changed output encoding to UTF-8 for Windows PowerShell (PSReadLine < 2.1.0)" -ForegroundColor Yellow
    Write-Host "Use 'Reset-OutputEncoding' to reset it back to the initial encoding" -ForegroundColor Yellow

    function Reset-OutputEncoding {
        [System.Console]::OutputEncoding = $script:InitialOutputEncoding
        "Output encoding: reset to initial ($($script:InitialOutputEncoding.WebName))" | Write-Host -ForegroundColor Yellow
    }
}

foreach ($psFile in @($PROFILE | Split-Path -Parent | Join-Path -ChildPath "lib" | Get-ChildItem)) {
    if ($psFile.Extension -ne ".ps1") { continue }
    if ($psFile.FullName -eq $PROFILE) { continue }
    . $psFile.FullName
}


function prompt {
    if ($script:IsWindowsPowerShell) {
        Write-Host "[Win]" -ForegroundColor DarkGray -NoNewline
    }
    $p = $pwd.ProviderPath
    if ($p -eq $env:USERPROFILE) {
        "~" | Write-Host -ForegroundColor Blue
    }
    else {
        $p.Replace($env:USERPROFILE, "~") | Write-Host -ForegroundColor Blue
    }

    return "> "
}

# https://github.com/ajeetdsouza/zoxide
Invoke-Expression (& { (zoxide init powershell | Out-String) })
