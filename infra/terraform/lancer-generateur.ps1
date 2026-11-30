# Lance le serveur du livret au prénom, de bout en bout.
# A lancer depuis VS Code (terminal PowerShell), dans ce dossier :
#   powershell -ExecutionPolicy Bypass -File .\lancer-generateur.ps1
# Ce que Birane fait : taper "yes" une fois.
# Les clés Scaleway sont lues dans gemmw-data\.env (jamais envoyé sur GitHub) et effacées du terminal après usage.

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
$projet = Resolve-Path "$PSScriptRoot\..\..\..\.."   # dossier "Projet Famille.mw"

Write-Host "`n=== 1/6 Clés Scaleway (lues dans gemmw-data\.env) ===" -ForegroundColor Cyan
$fichierEnv = Resolve-Path "$PSScriptRoot\..\..\.env"
foreach ($ligne in Get-Content $fichierEnv) {
    if ($ligne -match '^\s*(SCW_[A-Z_]+)\s*=\s*"?([^"#]*?)"?\s*$') {
        Set-Item -Path "Env:$($Matches[1])" -Value $Matches[2].Trim()
    }
}
if (-not $env:SCW_ACCESS_KEY -or -not $env:SCW_SECRET_KEY) { throw "Clés Scaleway introuvables dans gemmw-data\.env : préviens Claude." }
if (-not $env:SCW_DEFAULT_PROJECT_ID) { $env:SCW_DEFAULT_PROJECT_ID = "17e6dba0-b1ad-4e65-a6c2-c9105a45d813" }
Write-Host "Clés trouvées."

$cle = (Get-Content "$HOME\.ssh\id_ed25519.pub" -Raw).Trim()
$ip = (Invoke-RestMethod "https://api.ipify.org") + "/32"
Write-Host "Ton adresse internet (seule autorisée en SSH) : $ip"

Write-Host "`n=== 2/6 Création du serveur (tape yes quand Terraform le demande) ===" -ForegroundColor Cyan
# Terraform tourne dans Docker : Windows bloque le module Scaleway de Terraform installé sur le PC.
docker info *> $null
if ($LASTEXITCODE -ne 0) { throw "Docker Desktop n'est pas lancé : ouvre-le, attends qu'il soit prêt, puis relance ce script." }
$infra = (Resolve-Path "$PSScriptRoot\..").Path
$tf = @("run", "--rm", "-it", "-v", "${infra}:/infra", "-w", "/infra/terraform",
        "-e", "SCW_ACCESS_KEY", "-e", "SCW_SECRET_KEY", "-e", "SCW_DEFAULT_PROJECT_ID", "-e", "SCW_DEFAULT_ORGANIZATION_ID",
        "-e", "TF_DATA_DIR=/infra/terraform/.terraform-linux",
        "hashicorp/terraform:1.9")
docker @tf init -input=false
if ($LASTEXITCODE -ne 0) { throw "Terraform init a échoué : copie le message rouge à Claude." }
docker @tf apply -var "cle_ssh_publique=$cle" -var "ip_admin=$ip" -var "domaine=generateur.famillemw.fr"
if ($LASTEXITCODE -ne 0) { throw "Terraform a échoué : copie le message rouge à Claude." }
$serveur = (docker run --rm -v "${infra}:/infra" -w /infra/terraform -e TF_DATA_DIR=/infra/terraform/.terraform-linux hashicorp/terraform:1.9 output -raw ip_publique)
Write-Host "Serveur créé : $serveur"
Remove-Item Env:SCW_SECRET_KEY, Env:SCW_ACCESS_KEY -ErrorAction SilentlyContinue

Write-Host "`n=== 3/6 Attente de l'installation du serveur (5 à 10 min) ===" -ForegroundColor Cyan
$ssh = @("-o", "StrictHostKeyChecking=accept-new", "-o", "ConnectTimeout=10", "root@$serveur")
for ($i = 1; $i -le 40; $i++) {
    ssh @ssh "cloud-init status --wait > /dev/null && docker --version" 2>$null
    if ($LASTEXITCODE -eq 0) { break }
    Write-Host "  pas encore prêt, nouvel essai dans 20 s ($i/40)"
    Start-Sleep 20
}
if ($LASTEXITCODE -ne 0) { throw "Le serveur ne répond pas en SSH : préviens Claude." }

Write-Host "`n=== 4/6 Clé secrète du générateur ===" -ForegroundColor Cyan
$octets = New-Object byte[] 32
[Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($octets)
$apiCle = -join ($octets | ForEach-Object { $_.ToString("x2") })
ssh @ssh "grep -q '^GEMMW_API_CLE=' /opt/gemmw/.env || echo 'GEMMW_API_CLE=$apiCle' >> /opt/gemmw/.env; chmod 600 /opt/gemmw/.env"

Write-Host "`n=== 5/6 Livrets et police vers le serveur ===" -ForegroundColor Cyan
$mots = Join-Path $projet "02 Livrets\Mots invariables"
scp -o StrictHostKeyChecking=accept-new "$mots\Mes_mots_invariables_avec_Talo_PRENOM.pdf" "root@${serveur}:/srv/gemmw/livrets/mots-invariables.pdf"
scp "$mots\Livret_plastifie_a_relier_PRENOM.pdf" "root@${serveur}:/srv/gemmw/livrets/mots-invariables-plastifie.pdf"
scp (Join-Path $projet "03 Marque\Polices\Fredoka-SemiBold.ttf") "root@${serveur}:/srv/gemmw/polices/"

Write-Host "`n=== 6/6 Démarrage du générateur (2 à 5 min) ===" -ForegroundColor Cyan
ssh @ssh "cd /opt/gemmw && docker compose up -d --build"
Start-Sleep 30
ssh @ssh "curl -s -H 'Host: generateur.famillemw.fr' http://localhost/sante -o /dev/null -w '%{http_code}' || true"

$lignes = "define( 'GEMMW_GENERATEUR_URL', 'https://generateur.famillemw.fr' );`r`ndefine( 'GEMMW_GENERATEUR_CLE', '$apiCle' );"
Set-Clipboard -Value $lignes
Write-Host "`n=== FINI ===" -ForegroundColor Green
Write-Host "Les 2 lignes pour wp-config.php sont copiées dans le presse-papiers."
Write-Host "cPanel > Gestionnaire de fichiers > public_html > wp-config.php > Modifier,"
Write-Host "colle-les juste avant la ligne « C'est tout, ne touchez pas à ce qui suit », puis Enregistrer."
Write-Host "Ensuite, dis « c'est fait » à Claude. Ne colle pas ces lignes dans la conversation."
