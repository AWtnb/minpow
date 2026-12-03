using namespace Microsoft.PowerShell

$progressPreference = "silentlyContinue"

[System.Console]::OutputEncoding = [System.Text.Encoding]::GetEncoding("utf-8")
"Output encoding: {0}" -f [System.Console]::OutputEncoding.EncodingName | Write-Host -ForegroundColor Yellow

function Reset-OutputEncodingToSJIS {
    [System.Console]::OutputEncoding = [System.Text.Encoding]::GetEncoding("shift_jis")
    "Output encoding: reset to default (shift_jis)" | Write-Host -ForegroundColor Yellow
}

Set-PSReadlineOption -HistoryNoDuplicates `
    -BellStyle None `
    -AddToHistoryHandler {
    param ($command)
    switch -regex ($command) {
        "SKIPHISTORY" {return $false}
    }
    return $true
}
if ([version]"2.1.0" -le (Get-Module PSReadLine).Version) {
    Set-PSReadlineOption -PredictionSource History
}

Set-PSReadLineKeyHandler -Key "ctrl+n" -Function AcceptNextSuggestionWord
Set-PSReadLineKeyHandler -Key "ctrl+r" -ScriptBlock {
    [PSConsoleReadLine]::RevertLine()
    [PSConsoleReadLine]::Insert('<#SKIPHISTORY#> . $PROFILE')
    [PSConsoleReadLine]::AcceptLine()
}
Set-PSReadLineKeyHandler -Key "ctrl+d" -ScriptBlock {
    [PSConsoleReadLine]::RevertLine()
    [PSConsoleReadLine]::Insert('<#SKIPHISTORY#> exit')
    [PSConsoleReadLine]::AcceptLine()
}
Set-PSReadLineKeyHandler -Key "alt+c" -ScriptBlock {
    [PSConsoleReadLine]::Insert('|scb')
}
Set-PSReadLineKeyHandler -Key "alt+l" -ScriptBlock {
    [PSConsoleReadLine]::Insert('|')
}
Set-PSReadLineKeyHandler -Key "alt+v" -ScriptBlock {
    [PSConsoleReadLine]::Insert("|sv ")
}
Set-PSReadLineKeyHandler -Key "ctrl+k,s" -ScriptBlock {
    [PSConsoleReadLine]::Insert("|select -")
    [PSConsoleReadLine]::MenuComplete()
}
Set-PSReadLineKeyHandler -Key "ctrl+k,w" -ScriptBlock {
    [PSConsoleReadLine]::Insert("|?{}")
    [PSConsoleReadLine]::BackwardChar()
}
Set-PSReadLineKeyHandler -Key "ctrl+k,f" -ScriptBlock {
    [PSConsoleReadLine]::Insert("|%{}")
    [PSConsoleReadLine]::BackwardChar()
}
Set-PSReadLineKeyHandler -Key "ctrl+V", "alt+p" -ScriptBlock {
    (Get-Clipboard).Split("`n").ForEach({$_.Replace("`r", "")}) | Set-Variable -Name "CLIPPING" -Scope Global
    
    $line = $pos = $null
    [PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$pos)
    if ($line.Trim() -eq "") {
        [PSConsoleReadLine]::Insert('$CLIPPING')
    }
}

function sum {
    $n = 0
    $args | ForEach-Object {$n += $_}
    return $n
}

function sieve ([switch]$net) {
    $input | Where-Object {
        $target = if ($net) { $_ -replace "\s" } else { $_ }
        return $target -ne ""
    }
}

function dupl {
    param(
        [switch]$ignoreCase
        ,[switch]$all
    )
    $input | Group-Object -CaseSensitive:(-not $ignoreCase) | Where-Object {
        if ($all) {
            return $_
        }
        return $_.Count -gt 1
    } | Sort-Object Count -Stable | Select-Object Name, Count | Write-Output
}

function uq {
    param (
        [parameter(ValueFromPipeline = $true)]$inputLine
    )
    $stack = New-Object System.Collections.ArrayList
    @($input).ForEach({
            if ($_ -cnotin $stack) {
                $stack.Add($_) > $null
            }
        })
    return $stack
}

function rl {
    param (
        [string]$from
        ,[string]$to = ""
        ,[switch]$case
        ,[switch]$simple
    )
    $pattern = $from
    $replacement = $to
    if ($simple) {
        $pattern = [regex]::Escape($from)
        $replacement = $to.Replace('$', '$$')
    }
    $input | ForEach-Object {
        $line = $_ -as [string]
        if ($case) {
            return $line -creplace $pattern, $replacement
        }
        return $line -replace $pattern, $replacement
    }
}

function fzghq {
    $root = (ghq root).Trim()
    $result = @(ghq list | fzf --expect="ctrl-n")
    if ($result.Count -eq 0) {
        return
    }

    $key = $result[0]
    if ($result.Count -lt 2) {
        return
    }

    $selected = $result[1]
    if ([string]::IsNullOrEmpty($selected)) {
        return
    }

    $path = Join-Path $root $selected

    if ($key -eq "ctrl-n") {
        code $path
        return
    }

    Set-Location $path
}

Set-PSReadLineKeyHandler -Key "ctrl+g" -ScriptBlock {
    [PSConsoleReadLine]::RevertLine()
    [PSConsoleReadLine]::Insert('<#SKIPHISTORY#> fzghq')
    [PSConsoleReadLine]::AcceptLine()
}

function fromTSV {
    param(
        [switch]$headerless
    )
    $lines = @($input)
    if (-not $headerless -and $lines.Count -lt 2) {
        Write-Error "Input must contain at least two lines when headerless is not specified."
        return
    }
    if ($headerless -and $lines.Count -gt 0) {
        $columnCount = ($lines[0] -split "`t").Count
        $header = 1..$columnCount | ForEach-Object { "col{0}" -f $_ }
        $lines = @(($header -join "`t")) + $lines
    }
    $lines | ConvertFrom-Csv -Delimiter "`t"
}

function prompt {
    $p = $pwd.ProviderPath
    $d = ($p | Split-Path -Parent)
    if ($d -and -not $d.EndsWith("\")) {$d += "\"}
    $d | Write-Host -ForegroundColor DarkGray -NoNewline
    $l = $p | Split-Path -Leaf
    $color = if ($l -eq "desktop") { "Blue" } else { "Magenta" }
    $l | Write-Host -ForegroundColor $color
    return "> "
}

# https://github.com/ajeetdsouza/zoxide
Invoke-Expression (& { (zoxide init powershell | Out-String) })
