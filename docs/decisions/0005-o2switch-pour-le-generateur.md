# 0005. Le générateur chez o2switch, sur l'hébergement du site

Date : 2026-11-30 · Statut : acceptée · Remplace : 0004

## Contexte

Le serveur Scaleway prévu par la décision 0004 n'a jamais pu être créé : le quota de machines DEV1-S
est resté à zéro malgré l'identité validée. Sur le PC de travail, Windows (Smart App Control) bloquait
aussi le module Scaleway de Terraform. Pendant ce temps, l'hébergement o2switch du site, déjà payé,
propose des applications Python dans cPanel (Passenger).

## Décision

Le service FastAPI du générateur tourne chez o2switch, à l'adresse generateur.famillemw.fr, derrière
Passenger, avec l'adaptateur a2wsgi (Passenger parle WSGI, FastAPI parle ASGI). Certificat Let's Encrypt
pour ce seul nom. La clé partagée avec la boutique est créée sur le serveur et lue dans wp-config.php.
Fichiers dans `infra/o2switch/`. Le compte Scaleway a été vidé puis fermé le 1er décembre 2026.

Écartés : attendre une hausse du quota Scaleway (délai inconnu, et 6 € par mois de plus), un autre
fournisseur de serveur (même travail d'installation, nouvelle dépense).

## Conséquences

Aucune dépense en plus. Pas de Docker en production : l'image Docker reste construite et testée
par la CI, comme preuve que le service est portable. Le Terraform reste dans `infra/terraform/` comme
trace de l'autre chemin, mais n'est plus vérifié par la CI. À revoir si le générateur doit tenir beaucoup
plus de commandes que l'hébergement mutualisé ne le permet.
