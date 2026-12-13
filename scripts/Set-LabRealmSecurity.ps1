[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateSet('Plan', 'Apply', 'Check')]
    [string]$Mode = 'Plan',
    [uri]$Server = 'http://127.0.0.1:8080',
    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9_.-]*$')]
    [string]$Realm = 'lab',
    [pscredential]$Credential
)

$ErrorActionPreference = 'Stop'

if ($Realm -ieq 'master') { throw 'Choose the application realm for the lab.' }
if (-not $Server.IsAbsoluteUri -or $Server.UserInfo -or $Server.Query -or $Server.Fragment -or
    ($Server.Scheme -ne 'https' -and ($Server.Scheme -ne 'http' -or -not $Server.IsLoopback))) {
    throw 'Use an HTTPS Keycloak base URL, or HTTP on localhost for the local lab.'
}

$realmUrl = $Server.AbsoluteUri.TrimEnd('/') + '/admin/realms/' + [uri]::EscapeDataString($Realm)
$tokenUrl = $Server.AbsoluteUri.TrimEnd('/') + '/realms/master/protocol/openid-connect/token'
$request = @{ TimeoutSec = 15; MaximumRedirection = 0 }

if (-not $Credential) {
    $Credential = Get-Credential -Message 'Enter the administrator account for this Keycloak lab.'
    if (-not $Credential) { throw 'A Keycloak administrator account is required.' }
}

try {
    $tokenResponse = Invoke-RestMethod @request -Uri $tokenUrl -Method Post -ContentType 'application/x-www-form-urlencoded' -Body @{
        grant_type = 'password'
        client_id = 'admin-cli'
        username = $Credential.UserName
        password = $Credential.GetNetworkCredential().Password
    }
} catch {
    throw "Could not authenticate to the Keycloak lab at $Server. Check that it is running and use its master administrator account."
}
if (-not $tokenResponse.access_token) { throw 'Keycloak did not return an administrator access token.' }
$request.Headers = @{ Authorization = 'Bearer ' + $tokenResponse.access_token }

function Get-RealmConfiguration {
    try {
        Invoke-RestMethod @request -Uri $realmUrl -Method Get
    } catch {
        if ($_.Exception.Response -and [int]$_.Exception.Response.StatusCode -eq 404) {
            throw "Realm '$Realm' is missing. Sync and import Nam's realm before applying the configuration."
        }
        throw
    }
}

function Get-ConfigurationChanges {
    param($Current)

    $policies = [ordered]@{}
    $currentPasswordPolicy = ([string]$Current.passwordPolicy).Trim()
    if ($currentPasswordPolicy) {
        foreach ($policy in ($currentPasswordPolicy -csplit ' and ')) {
            $name = ($policy -split '\(', 2)[0].Trim()
            $policies[$name] = $policy.Trim()
        }
    }
    $labPolicies = [ordered]@{
        length = 'length(12)'
        upperCase = 'upperCase(1)'
        lowerCase = 'lowerCase(1)'
        digits = 'digits(1)'
        specialChars = 'specialChars(1)'
        notUsername = 'notUsername'
        passwordHistory = 'passwordHistory(5)'
        forceExpiredPasswordChange = 'forceExpiredPasswordChange(90)'
    }
    foreach ($name in $labPolicies.Keys) { $policies[$name] = $labPolicies[$name] }

    $desired = [ordered]@{
        passwordPolicy = ($policies.Values -join ' and ')
        ssoSessionIdleTimeout = 900
        ssoSessionMaxLifespan = 28800
        bruteForceProtected = $true
        permanentLockout = $false
        bruteForceStrategy = 'MULTIPLE'
        failureFactor = 5
        waitIncrementSeconds = 60
        maxFailureWaitSeconds = 300
        maxDeltaTimeSeconds = 900
        quickLoginCheckMilliSeconds = 1000
        minimumQuickLoginWaitSeconds = 60
    }
    $changes = [ordered]@{}
    foreach ($name in $desired.Keys) {
        if ($null -eq $Current.$name -or $desired[$name] -cne $Current.$name) {
            $changes[$name] = $desired[$name]
        }
    }
    return $changes
}

$current = Get-RealmConfiguration
if ($current.realm -cne $Realm) { throw 'The realm returned by Keycloak did not match the requested realm.' }
$changes = Get-ConfigurationChanges -Current $current
if ($changes.Count -eq 0) {
    Write-Output "Realm '$Realm' already matches the lab policy."
    return
}

foreach ($name in $changes.Keys) {
    [pscustomobject]@{ Setting = $name; Current = $current.$name; Desired = $changes[$name] }
}
if ($Mode -eq 'Check') { throw "Realm '$Realm' differs from the lab policy." }
if ($Mode -eq 'Plan') { return }

if ($PSCmdlet.ShouldProcess($realmUrl, 'Apply the lab password, session, and temporary lockout settings')) {
    Invoke-RestMethod @request -Uri $realmUrl -Method Put -ContentType 'application/json' -Body ($changes | ConvertTo-Json -Compress) | Out-Null
    $remaining = Get-ConfigurationChanges -Current (Get-RealmConfiguration)
    if ($remaining.Count -ne 0) { throw 'Keycloak did not retain all expected values. Review the realm and run -Mode Check.' }
    Write-Output "Applied and verified the lab policy for realm '$Realm'."
}
