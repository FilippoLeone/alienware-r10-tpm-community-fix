# Exports only public UEFI variables. Never overwrites an existing backup.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Destination)
$ErrorActionPreference = 'Stop'
$items = foreach ($name in 'PK','KEK','db','dbx') {
    $bytes = (Get-SecureBootUEFI -Name $name).Bytes
    if (!$bytes.Length) { throw "Missing $name. Stop." }
    [pscustomobject]@{ Name = $name; Bytes = $bytes }
}
$dir = New-Item -ItemType Directory -Path $Destination
foreach ($item in $items) {
    $path = Join-Path $dir.FullName ($item.Name + '.esl')
    [IO.File]::WriteAllBytes($path, $item.Bytes)
    if ([Convert]::ToBase64String([IO.File]::ReadAllBytes($path)) -cne [Convert]::ToBase64String($item.Bytes)) {
        throw "Read-back failed for $path"
    }
    Get-FileHash -LiteralPath $path -Algorithm SHA256
}
