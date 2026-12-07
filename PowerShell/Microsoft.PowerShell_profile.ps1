$progressPreference = "silentlyContinue"

[System.Console]::OutputEncoding = [System.Text.Encoding]::GetEncoding("utf-8")
function Reset-OutputEncodingToSJIS {
    [System.Console]::OutputEncoding = [System.Text.Encoding]::GetEncoding("shift_jis")
    "Output encoding: reset to default (shift_jis)" | Write-Host -ForegroundColor Yellow
}

foreach ($psFile in @($PROFILE | Split-Path -Parent | Join-Path -ChildPath "lib" | Get-ChildItem)) {
    if ($psFile.Extension -ne ".ps1") { continue }
    if ($psFile.FullName -eq $PROFILE) { continue }
    . $psFile.FullName
}

function prompt {
    "[PS]" | Write-Host -NoNewline -ForegroundColor DarkGray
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
