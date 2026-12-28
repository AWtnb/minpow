New-Module -Name PromptPrivate -ScriptBlock {
    $script:Esc = [char]27

    <#
    .SYNOPSIS
    Wrap text with an ANSI SGR color code.
    #>
    function Format-Ansi {
        param(
            [string]$Text,
            [string]$Code
        )
        return "$($script:Esc)[$($Code)m$Text$($script:Esc)[0m"
    }

    <#
    .SYNOPSIS
    Return the current directory with the home path abbreviated to "~".
    #>
    function Get-PromptDir {
        $p = $PWD.ProviderPath
        if ($p -eq $env:USERPROFILE) {
            return Format-Ansi "~" "94"
        }
        $short = $p.Replace($env:USERPROFILE, "~")
        return Format-Ansi $short "94"
    }

    <#
    .SYNOPSIS
    Parse "git status --porcelain=2 --branch" and format the branch name,
    ahead/behind counts, and staged/unstaged change counts.
    #>
    function Get-PromptGitStatus {
        $lines = git --no-optional-locks status --porcelain=2 --branch 2>$null
        if ($LASTEXITCODE -ne 0) {
            return ""
        }

        $branch = ""
        $hasUpstream = $false
        $ahead = 0
        $behind = 0
        $staged = @{ A = 0; M = 0; D = 0 }
        $unstaged = @{ A = 0; M = 0; D = 0 }
        $untracked = 0
        $conflict = 0

        foreach ($line in $lines) {
            $parts = $line -split " ", 3
            $kind = $parts[0]

            if ($kind -eq "#") {
                if ($parts[1] -eq "branch.oid") {
                    $branch = "(HEAD detached at $($parts[2].Substring(0, 7)))"
                    continue
                }
                if ($parts[1] -eq "branch.head") {
                    if ($parts[2] -ne "(detached)") {
                        $branch = $parts[2]
                    }
                    continue
                }
                if ($parts[1] -eq "branch.upstream") {
                    $hasUpstream = $true
                    continue
                }
                if ($parts[1] -eq "branch.ab") {
                    $ab = $parts[2] -split " "
                    $ahead = [int]$ab[0].TrimStart("+")
                    $behind = [int]$ab[1].TrimStart("-")
                }
                continue
            }

            if ($kind -eq "?") {
                $untracked++
                continue
            }
            if ($kind -eq "u") {
                $conflict++
                continue
            }
            if ($kind -ne "1" -and $kind -ne "2") {
                continue
            }

            $xy = $parts[1].ToCharArray()
            $x = [string]$xy[0]
            $y = [string]$xy[1]
            if ($staged.ContainsKey($x)) { $staged[$x]++ }
            if ($unstaged.ContainsKey($y)) { $unstaged[$y]++ }
        }

        $out = Format-Ansi $branch "90;1"
        if ($hasUpstream -and $ahead -eq 0 -and $behind -eq 0) {
            $out += " " + (Format-Ansi "=" "36")
        }
        if (0 -lt $ahead) {
            $out += " " + (Format-Ansi "+$ahead" "32")
        }
        if (0 -lt $behind) {
            $out += " " + (Format-Ansi "-$behind" "93;1")
        }

        $stagedText = ""
        if (0 -lt $staged.A) { $stagedText += " " + (Format-Ansi "A$($staged.A)" "32") }
        if (0 -lt $staged.M) { $stagedText += " " + (Format-Ansi "M$($staged.M)" "33") }
        if (0 -lt $staged.D) { $stagedText += " " + (Format-Ansi "D$($staged.D)" "31") }
        if ($stagedText) {
            $out += " | " + (Format-Ansi "S" "34") + ":" + $stagedText
        }

        $unstagedText = ""
        if (0 -lt $conflict) { $unstagedText += " " + (Format-Ansi "C$conflict" "95;1") }
        if (0 -lt $untracked) { $unstagedText += " " + (Format-Ansi "N$untracked" "32") }
        if (0 -lt $unstaged.M) { $unstagedText += " " + (Format-Ansi "M$($unstaged.M)" "33") }
        if (0 -lt $unstaged.D) { $unstagedText += " " + (Format-Ansi "D$($unstaged.D)" "31") }
        if ($unstagedText) {
            $out += " | " + (Format-Ansi "U" "90") + ":" + $unstagedText
        }

        return "[$out]"
    }

    <#
    .SYNOPSIS
    Convert the origin URL to a web URL and return it as an OSC 8 hyperlink.
    #>
    function Get-PromptRemoteLink {
        $url = git --no-optional-locks remote get-url origin 2>$null
        if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($url)) {
            return ""
        }

        $url = $url.Trim()
        $url = $url -replace '^git@([^:]+):', 'https://$1/'
        $url = $url -replace '^ssh://git@([^/]+)/', 'https://$1/'
        $url = $url -replace '\.git$', ''

        $e = $script:Esc
        $label = Format-Ansi "[remote]" "35"
        return "$e]8;;$url$e\$label$e]8;;$e\"
    }

    <#
    .SYNOPSIS
    Build the prompt: dir, git status and remote link on the first line,
    and the indicator on the second line.
    When running as a subshell of xefm (XEFM_ACTIVE=1), a "[xefm]" badge is prepended.
    #>
    function Get-PromptText {
        param([bool]$Success)

        $parts = @()

        if ($env:XEFM_ACTIVE -eq "1") {
            $parts += Format-Ansi "[xefm]" "33;1"
        }

        $parts += Get-PromptDir

        $gitStatus = Get-PromptGitStatus
        if ($gitStatus) {
            $parts += $gitStatus
            $remote = Get-PromptRemoteLink
            if ($remote) {
                $parts += $remote
            }
        }

        $indicator = if ($Success) {
            Format-Ansi ">" "36"
        }
        else {
            Format-Ansi "x" "31"
        }

        return ($parts -join " ") + "`n$indicator "
    }

    # Only the prompt builder is exported; helpers stay private to this module.
    Export-ModuleMember -Function Get-PromptText
} > $null

# The global prompt function is a thin wrapper.
# $? must be captured first because any later command overwrites it.
function global:prompt {
    $success = $?
    return Get-PromptText -Success $success
}