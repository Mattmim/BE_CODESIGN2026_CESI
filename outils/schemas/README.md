# Génération des schémas blocs

`gen_schemas.py` écrit le SVG du schéma bloc de chaque exercice dans `livrables/NN_.../schemas/`, et `render.js` les convertit en PNG (Chromium via Playwright, résolution x2).

```sh
python3 outils/schemas/gen_schemas.py livrables
node outils/schemas/render.js livrables/*/schemas/schema_*.svg
```
