"""Point d'entrée du générateur au prénom chez o2switch (Setup Python App / Passenger).

La clé partagée avec la boutique n'est écrite qu'à un seul endroit : wp-config.php
(constante GEMMW_GENERATEUR_CLE). Ce fichier la relit au démarrage, sans la copier ailleurs.
"""

import os
import re
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)

WP_CONFIG = os.path.expanduser("~/public_html/wp-config.php")


def _cle_depuis_wp_config() -> str:
    try:
        with open(WP_CONFIG, encoding="utf-8", errors="ignore") as f:
            texte = f.read()
    except OSError:
        return ""
    m = re.search(r"define\(\s*['\"]GEMMW_GENERATEUR_CLE['\"]\s*,\s*['\"]([^'\"]+)['\"]", texte)
    return m.group(1) if m else ""


os.environ.setdefault("GEMMW_LIVRETS_DIR", os.path.join(ICI, "livrets"))
os.environ.setdefault("GEMMW_POLICE", os.path.join(ICI, "polices", "Fredoka-SemiBold.ttf"))
if not os.environ.get("GEMMW_API_CLE"):
    os.environ["GEMMW_API_CLE"] = _cle_depuis_wp_config()

from a2wsgi import ASGIMiddleware  # noqa: E402

from gemmw.api.app import app  # noqa: E402

application = ASGIMiddleware(app)
