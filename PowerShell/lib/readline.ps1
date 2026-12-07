using namespace Microsoft.PowerShell

Set-PSReadlineOption -HistoryNoDuplicates -BellStyle None -AddToHistoryHandler {
    param ([string]$line)
    if ($line -eq "exit") { return $false }
    if ($line.StartsWith(".")) {
        $parts = $line -split "\s+"
        if ($parts.Count -eq 2 -and $parts[-1] -eq '$PROFILE') {
            return $false
        }
    }
    return $true
}

if ([version]"2.1.0" -le (Get-Module PSReadLine).Version) {
    Set-PSReadlineOption -PredictionSource History
    Set-PSReadLineKeyHandler -Key "ctrl+n" -Function AcceptNextSuggestionWord
}

Set-PSReadLineKeyHandler -Key "tab" -Function MenuComplete

Set-PSReadLineKeyHandler -Key "ctrl+u" -Function RevertLine

Set-PSReadLineKeyHandler -Key "alt+f" -BriefDescription "OpenXefm" -LongDescription "Open xefm with the current directory on the left and the Desktop on the right" -ScriptBlock {
    [PSConsoleReadLine]::RevertLine()
    [PSConsoleReadLine]::Insert('xefm --left . --right ~/Desktop')
    [PSConsoleReadLine]::AcceptLine()
}

Set-PSReadLineKeyHandler -Key "alt+r" -BriefDescription "ReloadProfile" -LongDescription "Replace the current command line with '. $PROFILE' and execute it" -ScriptBlock {
    [PSConsoleReadLine]::RevertLine()
    [PSConsoleReadLine]::Insert('. $PROFILE')
    [PSConsoleReadLine]::AcceptLine()
}

Set-PSReadLineKeyHandler -Key "ctrl+d" -BriefDescription "Exit" -LongDescription "Replace the current command line with 'exit' and execute it" -ScriptBlock {
    [PSConsoleReadLine]::RevertLine()
    [PSConsoleReadLine]::Insert('exit')
    [PSConsoleReadLine]::AcceptLine()
}

Set-PSReadLineKeyHandler -Key "alt+c" -BriefDescription "AppendSetClipboardPipeline" -LongDescription "Insert '|scb' at the current cursor position" -ScriptBlock {
    [PSConsoleReadLine]::Insert('|scb')
}

Set-PSReadLineKeyHandler -Key "alt+l" -BriefDescription "InsertPipelineOperator" -LongDescription "Insert a pipeline operator at the current cursor position" -ScriptBlock {
    [PSConsoleReadLine]::Insert('|')
}

Set-PSReadLineKeyHandler -Key "alt+v" -BriefDescription "AppendSetVariablePipeline" -LongDescription "Insert '|sv ' at the current cursor position" -ScriptBlock {
    [PSConsoleReadLine]::Insert("|sv ")
}

Set-PSReadLineKeyHandler -Key "ctrl+k,s" -BriefDescription "InsertSelectPipeline" -LongDescription "Insert '|select -' and open menu completion" -ScriptBlock {
    [PSConsoleReadLine]::Insert("|select -")
    [PSConsoleReadLine]::MenuComplete()
}

Set-PSReadLineKeyHandler -Key "ctrl+k,w" -BriefDescription "InsertWherePipeline" -LongDescription "Insert '|?{}' and move the cursor inside the braces" -ScriptBlock {
    [PSConsoleReadLine]::Insert("|?{}")
    [PSConsoleReadLine]::BackwardChar()
}

Set-PSReadLineKeyHandler -Key "ctrl+k,f" -BriefDescription "InsertForEachPipeline" -LongDescription "Insert '|%{}' and move the cursor inside the braces" -ScriptBlock {
    [PSConsoleReadLine]::Insert("|%{}")
    [PSConsoleReadLine]::BackwardChar()
}

Set-PSReadLineKeyHandler -Key "ctrl+V", "alt+p" -BriefDescription "StoreClipboardAsVariable" -LongDescription 'Store clipboard text in the global $CLIPPING variable and insert ''$CLIPPING'' when the line is empty' -ScriptBlock {
    (Get-Clipboard).Split("`n").ForEach({$_.Replace("`r", "")}) | Set-Variable -Name "CLIPPING" -Scope Global
    $line = $pos = $null
    [PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$pos)
    if ($line.Trim() -eq "") {
        [PSConsoleReadLine]::Insert('$CLIPPING')
    }
}

Set-PSReadLineKeyHandler -Key "ctrl+g" -BriefDescription "OpenGhqRepository" -LongDescription "Select a ghq repository with fzf, then change directory or open it in VS Code" -ScriptBlock {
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
    [PSConsoleReadLine]::AcceptLine()
}

Set-PSReadLineKeyHandler -Key "ctrl+r" -BriefDescription "FzfHistory" -LongDescription "Select command history with fzf and insert it into the buffer" -ScriptBlock {
    $historyPath = (Get-PSReadLineOption).HistorySavePath
    if (-not (Test-Path $historyPath)) {
        return
    }

    $line = $null
    $cursor = $null
    [PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)

    $history = Get-Content $historyPath | Select-Object -Unique
    [array]::Reverse($history)

    $selected = $history | fzf --no-sort --query="$line"
    if ([string]::IsNullOrEmpty($selected)) {
        return
    }

    [PSConsoleReadLine]::Replace(0, $line.Length, $selected)
    [PSConsoleReadLine]::EndOfLine()
}

Set-PSReadLineKeyHandler -Key "alt+w" -BriefDescription "WrapLineByParenthesis" -LongDescription "Wrap the entire line and move the cursor after the closing parenthesis or wrap selected string" -ScriptBlock {
    $selectionStart = $null
    $selectionLength = $null
    [PSConsoleReadLine]::GetSelectionState([ref]$selectionStart, [ref]$selectionLength)
    $line = $null
    $cursor = $null
    [PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)
    if ($selectionStart -ne -1) {
        [PSConsoleReadLine]::Replace($selectionStart, $selectionLength, "(" + $line.SubString($selectionStart, $selectionLength) + ")")
        [PSConsoleReadLine]::SetCursorPosition($selectionStart + $selectionLength + 2)
    }
    else {
        [PSConsoleReadLine]::Replace(0, $line.Length, '(' + $line + ')')
        [PSConsoleReadLine]::EndOfLine()
    }
}

Set-PSReadLineKeyHandler -Key "(","{","[" -BriefDescription "InsertPairedBraces" -LongDescription "Insert matching braces or wrap selection by matching braces" -ScriptBlock {
    param($key, $arg)
    $openChar = $key.KeyChar
    $closeChar = switch ($openChar) {
        <#case#> "(" { [char]")"; break }
        <#case#> "{" { [char]"}"; break }
        <#case#> "[" { [char]"]"; break }
    }

    $selectionStart = $null
    $selectionLength = $null
    [PSConsoleReadLine]::GetSelectionState([ref]$selectionStart, [ref]$selectionLength)
    $line = $null
    $cursor = $null
    [PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)

    if ($selectionStart -ne -1) {
        [PSConsoleReadLine]::Replace($selectionStart, $selectionLength, $openChar + $line.SubString($selectionStart, $selectionLength) + $closeChar)
        [PSConsoleReadLine]::SetCursorPosition($selectionStart + $selectionLength + 2)
        return
    }
    
    $nOpen = [regex]::Matches($line, [regex]::Escape($openChar)).Count
    $nClose = [regex]::Matches($line, [regex]::Escape($closeChar)).Count
    if ($nOpen -ne $nClose) {
        [PSConsoleReadLine]::Insert($openChar)
    }
    else {
        [PSConsoleReadLine]::Insert($openChar + $closeChar)
        [PSConsoleReadLine]::BackwardChar()
    }
}

Set-PSReadLineKeyHandler -Key '"',"'" -BriefDescription "smartQuotation" -LongDescription "Put quotation marks and move the cursor between them or put marks around the selection" -ScriptBlock {
    param($key, $arg)
    $mark = $key.KeyChar

    $selectionStart = $null
    $selectionLength = $null
    [PSConsoleReadLine]::GetSelectionState([ref]$selectionStart, [ref]$selectionLength)
    $line = $null
    $cursor = $null
    [PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)

    if ($selectionStart -ne -1) {
        [PSConsoleReadLine]::Replace($selectionStart, $selectionLength, $mark + $line.SubString($selectionStart, $selectionLength) + $mark)
        [PSConsoleReadLine]::SetCursorPosition($selectionStart + $selectionLength + 2)
        return
    }

    if ($line[$cursor] -eq $mark) {
        [PSConsoleReadLine]::SetCursorPosition($cursor + 1)
        return
    }

    $nMark = [regex]::Matches($line, $mark).Count
    if ($nMark % 2 -eq 1) {
        [PSConsoleReadLine]::Insert($mark)
    }
    else {
        [PSConsoleReadLine]::Insert($mark + $mark)
        [PSConsoleReadLine]::BackwardChar()
    }
}
