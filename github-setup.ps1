# github-setup.ps1
# Script para subir Presupuestario a GitHub.
# Requisito previo: tener `git` instalado y haber creado un repo VACIO en
# https://github.com/new (sin README, sin .gitignore, sin licencia).
#
# Uso:
#   1) Crear el repo en GitHub (Settings: Public o Private, lo que prefieras)
#   2) Ejecutar este script pasando tu usuario y nombre del repo:
#        .\github-setup.ps1 -GitHubUser TU_USUARIO -RepoName presupuestario

param(
    [Parameter(Mandatory = $true)] [string] $GitHubUser,
    [Parameter(Mandatory = $false)] [string] $RepoName = 'presupuestario',
    [Parameter(Mandatory = $false)] [ValidateSet('https', 'ssh')] [string] $Protocol = 'https'
)

$ErrorActionPreference = 'Stop'

# Comprobar que git esta disponible
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Error "git no esta instalado. Bajalo desde https://git-scm.com/download/win"
    exit 1
}

# Comprobar que ya hay un commit
$hasCommit = (& git rev-parse --verify HEAD 2>$null)
if (-not $hasCommit) {
    Write-Error "No hay commits locales. Inicializa git y commitea antes de correr este script."
    exit 1
}

# Construir URL
$repoUrl = if ($Protocol -eq 'ssh') {
    "git@github.com:${GitHubUser}/${RepoName}.git"
} else {
    "https://github.com/${GitHubUser}/${RepoName}.git"
}

Write-Host ""
Write-Host "Repositiorio destino: $repoUrl" -ForegroundColor Cyan
Write-Host ""

# Verificar si ya hay un remote
$existing = (& git remote get-url origin 2>$null)
if ($existing) {
    Write-Host "Ya existe un remote 'origin' apuntando a: $existing" -ForegroundColor Yellow
    $overwrite = Read-Host "Sobreescribirlo? (s/N)"
    if ($overwrite -ne 's' -and $overwrite -ne 'S') {
        Write-Host "Cancelado." -ForegroundColor Yellow
        exit 0
    }
    & git remote remove origin
}

& git remote add origin $repoUrl
& git push -u origin main

Write-Host ""
Write-Host "Listo. Tu codigo esta en:" -ForegroundColor Green
Write-Host "  $repoUrl" -ForegroundColor Green
Write-Host ""
Write-Host "Siguiente paso: ve a la pestana 'Actions' del repo. El primer build" -ForegroundColor Cyan
Write-Host "se dispara automaticamente. En ~5-8 min tendras el APK como artifact." -ForegroundColor Cyan
Write-Host "Actions -> build -> run ->Artifacts -> presupuestario-apk" -ForegroundColor Cyan
