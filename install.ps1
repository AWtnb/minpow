param (
    [switch]$WindowsPowerShell
)

$source = $PSScriptRoot | Join-Path -ChildPath "PowerShell"
$documents = [Environment]::GetFolderPath("MyDocuments")

if ($WindowsPowerShell) {
    $target = Join-Path $documents "WindowsPowerShell"
}
else {
    $target = Join-Path $documents "PowerShell"
}

Remove-Item -Path $target -Recurse -Force
New-Item -Path $target -Value $source -ItemType Junction -Force