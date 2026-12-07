using namespace Microsoft.PowerShell

Set-PSReadlineOption -HistoryNoDuplicates -BellStyle None
if ([version]"2.1.0" -le (Get-Module PSReadLine).Version) {
    Set-PSReadlineOption -PredictionSource History
    Set-PSReadLineKeyHandler -Key "ctrl+n" -Function AcceptNextSuggestionWord
}

Set-PSReadLineKeyHandler -Key "tab" -Function MenuComplete
Set-PSReadLineKeyHandler -Key "ctrl+u" -Function RevertLine
Set-PSReadLineKeyHandler -Key "alt+f" -ScriptBlock {
    [PSConsoleReadLine]::RevertLine()
    [PSConsoleReadLine]::Insert('xefm --left . --right ~/Desktop')
    [PSConsoleReadLine]::AcceptLine()
}
Set-PSReadLineKeyHandler -Key "alt+r" -ScriptBlock {
    [PSConsoleReadLine]::RevertLine()
    [PSConsoleReadLine]::Insert('. $PROFILE')
    [PSConsoleReadLine]::AcceptLine()
}
Set-PSReadLineKeyHandler -Key "ctrl+d" -ScriptBlock {
    [PSConsoleReadLine]::RevertLine()
    [PSConsoleReadLine]::Insert('exit')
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

Set-PSReadLineKeyHandler -Key "ctrl+g" -ScriptBlock {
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

    $path = "~" | Join-Path -ChildPath "ghq" | Join-Path -ChildPath $selected
    $cmd = if ($key -eq "ctrl-n") { "code" } else { "cd" }
    [PSConsoleReadLine]::Insert($cmd + " " + $path)
}