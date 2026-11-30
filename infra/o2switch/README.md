# Générateur au prénom chez o2switch

Depuis le 30 novembre 2026, le générateur tourne sur l'hébergement o2switch du site
(cPanel > Setup Python App), et non plus chez Scaleway (quota DEV1-S resté à 0, compte vidé).
Le dossier `infra/terraform` est gardé pour mémoire.

- Adresse : https://generateur.famillemw.fr (sous-domaine cPanel)
- Application Python 3.12, racine `~/gemmw-generateur`, démarrage `passenger_wsgi.py`, point d'entrée `application`
- Dépendances : `requirements.txt` (bouton « Exécuter Pip Install »)
- Code : copie de `src/gemmw/api/app.py` et `generateur.py` dans `~/gemmw-generateur/gemmw/api/`
- Livrets : `~/gemmw-generateur/livrets/<référence>.pdf` (mots-invariables, mots-invariables-plastifie)
- Police : `~/gemmw-generateur/polices/Fredoka-SemiBold.ttf`
- Clé : `GEMMW_GENERATEUR_CLE` dans `~/public_html/wp-config.php`, générée sur le serveur ;
  `passenger_wsgi.py` la relit au démarrage. Elle n'est écrite nulle part ailleurs.

FastAPI est une application ASGI ; Passenger parle WSGI : `a2wsgi` fait le pont.

Mettre à jour le code : remplacer les fichiers dans `~/gemmw-generateur/gemmw/api/`, puis « Redémarrer ».
