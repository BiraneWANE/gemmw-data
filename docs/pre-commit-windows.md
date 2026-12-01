# Vérifications pre-commit sous Windows

## Le problème (fin novembre 2026)

Windows refusait de lancer une partie des vérifications avant commit :
« Une stratégie de contrôle d'application a bloqué ce fichier » (WinError 4551).
C'est Smart App Control (Sécurité Windows > Contrôle des applications et du navigateur).

Ce qu'il bloque : les fichiers .exe sans signature et sans réputation.
- pip fabrique un petit .exe pour chaque outil (trailing-whitespace-fixer.exe,
  end-of-file-fixer.exe, check-added-large-files.exe) : chacun est unique, donc inconnu.
- le hook gitleaks d'origine compile son propre gitleaks.exe avec Go : unique, inconnu.
- ruff passe : son ruff.exe est le même pour tout le monde, il a une réputation.

On ne désactive pas Smart App Control : une fois coupé, il ne se réactive pas
sans réinstaller Windows.

## La solution retenue

Dans `.pre-commit-config.yaml` :
- les quatre vérifications de pre-commit-hooks sont lancées par
  `python -m pre_commit_hooks.<module>` au lieu de leur .exe ; python.exe est un
  fichier connu, il n'est pas bloqué. Les vérifications sont exactement les mêmes.
- gitleaks devient un hook `local` qui appelle le gitleaks officiel installé sur
  la machine (binaire publié par le projet, largement téléchargé).

Testé le 30/11/2026 sous Linux : les 7 vérifications passent sur le dépôt, et un
commit d'essai contenant un faux secret, une clé privée et des espaces en fin de
ligne est bien refusé.

## À faire une fois sur le PC

Dans un terminal PowerShell :

    winget install --id Gitleaks.Gitleaks -e

Fermer puis rouvrir VS Code (pour que gitleaks soit dans le PATH), puis dans le
dossier gemmw-data :

    gitleaks version
    uv run pre-commit run --all-files

Les 7 lignes doivent finir par « Passed ». Ensuite, commits normaux, sans --no-verify.

## Si Windows bloque encore quelque chose

1. Noter quelle ligne échoue et le message exact.
2. Si c'est gitleaks : le lancer par Docker à la place (Docker Desktop doit être
   ouvert). Remplacer le hook local par :

       - id: gitleaks
         name: gitleaks (secrets, Docker)
         language: docker_image
         entry: zricethezav/gitleaks:v8.21.2 git --pre-commit --redact --staged --verbose /src
         pass_filenames: false

3. Dernier recours : lancer git et pre-commit depuis WSL (Ubuntu), où Smart App
   Control ne s'applique pas.
