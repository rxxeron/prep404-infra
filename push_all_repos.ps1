param(
  [Parameter(Mandatory=$true)]
  [string]$GithubOwner,
  [switch]$CreateWithGhCli,
  [switch]$Private
)

$ErrorActionPreference = "Stop"
$ParentDir = Split-Path -Parent $PSScriptRoot

$Repos = @(
  "prep404-gateway",
  "prep404-auth-service",
  "prep404-exam-service",
  "prep404-battle-service",
  "prep404-ai-service",
  "prep404-analytics-notify-service",
  "prep404-cms-service",
  "prep404-billing-service",
  "prep404-admin",
  "prep404-landing",
  "prep404-pay",
  "prep404-infra"
)

foreach ($repo in $Repos) {
  $repoPath = Join-Path $ParentDir $repo
  if (-not (Test-Path $repoPath)) {
    Write-Warning "Skipping missing directory: $repoPath"
    continue
  }

  Push-Location $repoPath
  try {
    $remoteUrl = "https://github.com/$GithubOwner/$repo.git"
    if ($CreateWithGhCli) {
      $vis = if ($Private) { "--private" } else { "--public" }
      Write-Host "Creating GitHub repo $GithubOwner/$repo ($vis)..." -ForegroundColor Cyan
      gh repo create "$GithubOwner/$repo" $vis --source=. --remote=origin --push
    } else {
      $existing = git remote 2>$null
      if ($existing -contains "origin") {
        git remote set-url origin $remoteUrl
      } else {
        git remote add origin $remoteUrl
      }
      Write-Host "Pushing $repo -> $remoteUrl ..." -ForegroundColor Cyan
      git push -u origin main
    }
  } finally {
    Pop-Location
  }
}

Write-Host "`nAll Prep404 polyrepo microservices processed!" -ForegroundColor Green
