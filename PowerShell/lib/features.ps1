function code. { code $PWD.Path }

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

function Restart-CorvusSKKServer {
    $proc = Get-Process | Where-Object {$_.Name -eq "crvskkserv"}
    if ($proc) {
        $p = $proc.Path
        $proc | Stop-Process -Force
        Start-Process $p
    }
}

function Restart-CorvusSKK {
    param(
        [switch]$withServer
    )
    $proc = Get-Process | Where-Object {$_.Name -eq "imcrvmgr"}
    if ($proc) {
        $p = $proc.Path
        $proc | Stop-Process -Force
        Start-Process $p
    }
    if ($withServer) {
        Restart-CorvusSKKServer
    }
}