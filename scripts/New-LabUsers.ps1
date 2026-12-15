[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [string]$CsvPath,
    [uri]$Server = 'http://127.0.0.1:8080',
    [ValidateSet('lab', 'lab-thinh')]
    [string]$Realm = 'lab',
    [securestring]$AccessToken,
    [switch]$AllowAdminRole
)

$ErrorActionPreference = 'Stop'
if (-not $Server.IsAbsoluteUri -or $Server.UserInfo -or $Server.Query -or $Server.Fragment -or
    ($Server.Scheme -ne 'https' -and ($Server.Scheme -ne 'http' -or -not $Server.IsLoopback))) {
    throw 'Use HTTPS or HTTP on localhost for a local lab.'
}

$rows = @(Import-Csv -LiteralPath $CsvPath)
if ($rows.Count -eq 0) { throw 'The CSV must contain at least one account.' }
$seen = @{}
foreach ($row in $rows) {
    $row.Username = ([string]$row.Username).Trim().ToLowerInvariant()
    $row.Role = ([string]$row.Role).Trim().ToLowerInvariant()
    if ($row.Username -cnotmatch '^[a-z0-9][a-z0-9._-]{2,63}$' -or $seen.ContainsKey($row.Username)) {
        throw 'Use distinct usernames of 3–64 letters, digits, dots, underscores, or hyphens, starting with a letter or digit.'
    }
    if ($row.Role -ne 'viewer' -and ($row.Role -ne 'admin' -or -not $AllowAdminRole)) {
        throw "Invalid role for '$($row.Username)'. Use viewer, or explicitly opt in to admin with -AllowAdminRole."
    }
    $seen[$row.Username] = $true
}

if ($WhatIfPreference) {
    foreach ($row in $rows) {
        [void]$PSCmdlet.ShouldProcess("$Realm/$($row.Username)", "Provision disabled account with role $($row.Role)")
    }
    return
}

if (-not $AccessToken) { $AccessToken = Read-Host 'Short-lived Keycloak Admin API access token' -AsSecureString }
$token = [System.Net.NetworkCredential]::new('', $AccessToken).Password
if (-not $token) { throw 'An access token is required.' }
$request = @{ Headers = @{ Authorization = "Bearer $token" }; TimeoutSec = 15; MaximumRedirection = 0 }
$base = $Server.AbsoluteUri.TrimEnd('/') + '/admin/realms/' + $Realm
$roles = @{}
foreach ($role in ($rows.Role | Select-Object -Unique)) {
    $roles[$role] = Invoke-RestMethod @request -Uri "$base/roles/$role" -Method Get
    if (-not $roles[$role].id -or $roles[$role].name -cne $role -or $roles[$role].clientRole) {
        throw "Expected realm role '$role' was not returned."
    }
}

function Find-LabUser($Username) {
    $encoded = [uri]::EscapeDataString($Username)
    Invoke-RestMethod @request -Uri "$base/users?username=$encoded&exact=true" -Method Get |
        Where-Object { $_.username -ieq $Username }
}

foreach ($row in $rows) {
    $name = $row.Username
    if (-not $PSCmdlet.ShouldProcess("$Realm/$name", "Provision disabled account with role $($row.Role)")) { continue }

    $user = Find-LabUser $name
    if (-not $user) {
        $body = @{
            username = $name
            enabled = $false
            attributes = @{ labProvisioningRole = @($row.Role) }
        } | ConvertTo-Json -Depth 4 -Compress
        Invoke-RestMethod @request -Uri "$base/users" -Method Post -ContentType 'application/json' -Body $body | Out-Null
        $user = Find-LabUser $name
    }
    if (-not $user -or -not $user.id) { throw "User '$name' could not be read after provisioning." }
    if ($user.enabled -or ($user.attributes.labProvisioningRole -join ',') -cne $row.Role) {
        Write-Warning "Skipped existing account '$name'."
        continue
    }

    $mappingUrl = "$base/users/$($user.id)/role-mappings/realm"
    $role = $roles[$row.Role]
    $current = Invoke-RestMethod @request -Uri $mappingUrl -Method Get
    if ($role.id -cnotin $current.id) {
        $mapping = ConvertTo-Json -InputObject @(@{ id = $role.id; name = $role.name }) -Compress
        Invoke-RestMethod @request -Uri $mappingUrl -Method Post -ContentType 'application/json' -Body $mapping | Out-Null
        $current = Invoke-RestMethod @request -Uri $mappingUrl -Method Get
        if ($role.id -cnotin $current.id) { throw "Role mapping for '$name' could not be verified." }
    }
    [pscustomobject]@{ Username = $name; Role = $row.Role; Status = 'Provisioned (disabled)' }
}
