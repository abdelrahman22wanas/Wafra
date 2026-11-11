#requires -Version 5.1
<#
Creates or updates the local development owner account.

Local only: this script talks to the local Supabase admin API and the local
database container. The password comes from WAFRA_LOCAL_OWNER_PASSWORD (or a
gitignored .env file). Never commit the password or the service-role key.
#>
param(
  [string]$Email = 'owner@wafra.local',
  [string]$DisplayName = 'Local Owner'
)

$ErrorActionPreference = 'Stop'

if ($Email -notmatch '\.(local|test)$') {
  throw "Local owner email must end with .local or .test; got $Email."
}

if ($DisplayName -notmatch '^[\p{L}][\p{L} -]{0,119}$') {
  throw 'DisplayName may contain only letters, spaces and hyphens.'
}

function Get-DotEnvValue {
  param([string]$Path, [string]$Name)

  if (-not (Test-Path -LiteralPath $Path)) { return $null }

  foreach ($line in Get-Content -LiteralPath $Path) {
    $trimmed = $line.Trim()
    if ($trimmed -match "^\s*$([regex]::Escape($Name))\s*=\s*(.*)$") {
      $value = $Matches[1].Trim()
      if (($value.StartsWith('"') -and $value.EndsWith('"')) -or
          ($value.StartsWith("'") -and $value.EndsWith("'"))) {
        $value = $value.Substring(1, $value.Length - 2)
      }
      return $value
    }
  }

  return $null
}

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$password = $env:WAFRA_LOCAL_OWNER_PASSWORD
if (-not $password) {
  $password = Get-DotEnvValue (Join-Path $repoRoot '.env') 'WAFRA_LOCAL_OWNER_PASSWORD'
}
if (-not $password) {
  throw "WAFRA_LOCAL_OWNER_PASSWORD is not set. Put it in the environment or in $repoRoot\.env (gitignored)."
}

Push-Location $repoRoot
try {
  $status = supabase status -o json | ConvertFrom-Json
  $apiUrl = $status.API_URL.TrimEnd('/')
  $apiUri = [uri]$apiUrl
  if ($apiUri.Scheme -ne 'http' -or
      $apiUri.Host -notin @('127.0.0.1', 'localhost')) {
    throw "Refusing to seed a non-local Supabase API: $apiUrl"
  }
  $serviceKey = $status.SERVICE_ROLE_KEY
  $anonKey = $status.ANON_KEY

  $adminHeaders = @{
    apikey        = $serviceKey
    Authorization = "Bearer $serviceKey"
    'Content-Type' = 'application/json'
  }

  $userBody = @{
    email         = $Email
    password      = $password
    email_confirm = $true
    user_metadata = @{ display_name = $DisplayName }
  } | ConvertTo-Json -Depth 4

  $userId = $null
  try {
    $created = Invoke-RestMethod -Method Post -Uri "$apiUrl/auth/v1/admin/users" `
      -Headers $adminHeaders -Body $userBody
    $userId = $created.id
    Write-Output "auth user created: $Email"
  } catch {
    $statusCode = if ($_.Exception.Response) {
      [int]$_.Exception.Response.StatusCode
    } else {
      0
    }
    $errorBody = [string]$_.ErrorDetails.Message
    if ($statusCode -ne 422 -or $errorBody -notmatch 'already|exists|registered') {
      throw
    }

    $list = Invoke-RestMethod -Method Get `
      -Uri "$apiUrl/auth/v1/admin/users?page=1&per_page=1000" `
      -Headers $adminHeaders
    $existing = $list.users | Where-Object { $_.email -eq $Email } | Select-Object -First 1
    if (-not $existing) {
      throw "Auth user $Email already exists but was not found in the admin list."
    }

    $userId = $existing.id
    $updateBody = @{
      password      = $password
      email_confirm = $true
      user_metadata = @{ display_name = $DisplayName }
    } | ConvertTo-Json -Depth 4
    Invoke-RestMethod -Method Put -Uri "$apiUrl/auth/v1/admin/users/$userId" `
      -Headers $adminHeaders -Body $updateBody | Out-Null
    Write-Output "auth user updated: $Email"
  }

  if ($userId -notmatch '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$') {
    throw "Auth user id is not a GUID: $userId"
  }

  $dbContainer = docker ps --filter 'name=supabase_db_' --format '{{.Names}}' |
    Select-Object -First 1
  if (-not $dbContainer) {
    throw 'Local Supabase database container not found. Is the stack running?'
  }

  $displaySql = $DisplayName.Replace("'", "''")
  $sql = @"
insert into public.profiles (id)
values ('$userId')
on conflict (id) do nothing;

insert into public.portal_users (id, role, display_name, is_active, mfa_enrolled)
values ('$userId', 'owner', '$displaySql', true, false)
on conflict (id) do update
  set role = 'owner',
      display_name = excluded.display_name,
      is_active = true,
      updated_at = now();
"@

  docker exec -i $dbContainer psql -X -U postgres -d postgres `
    -v ON_ERROR_STOP=1 -c $sql
  if ($LASTEXITCODE -ne 0) {
    throw "psql failed with exit code $LASTEXITCODE"
  }

  $login = Invoke-RestMethod -Method Post `
    -Uri "$apiUrl/auth/v1/token?grant_type=password" `
    -Headers @{ apikey = $anonKey; 'Content-Type' = 'application/json' } `
    -Body (@{ email = $Email; password = $password } | ConvertTo-Json)

  Write-Output "portal role set: $Email -> owner (is_active=true)"
  Write-Output "password sign-in: token_type=$($login.token_type) expires_in=$($login.expires_in)"
} finally {
  Pop-Location
}
