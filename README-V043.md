# COORDO Flow V0.4.3 — Nuit de la Traversée

Correctif ciblé basé sur la V0.4.2 actuelle. Aucun changement de schéma Supabase, aucune migration SQL, aucune modification de public-config.js.

## Nouveautés
- Horaires sur deux jours : les minutes absolues sont conservées et les horaires affichés repassent à 00h00 après minuit.
- Import PDF : sections de la Traversée, plage 21h45–01h15, suites jusqu'à 04h00, repères sans durée et cellules sur plusieurs lignes.
- Contrôle de cohérence et export PDF compatibles avec un événement de 24 h maximum.
- Régie Live > Diffusion : thème Classique ou Nuit de la Traversée (noir et or), sélection automatique pour un titre qui contient « Traversée ». Le thème est transmis à l'écran distant sans modifier le temps restant, la session ni le lien. Les alertes de dépassement et les effets prioritaires restent inchangés.

- Thème global noir et or activé par défaut pour cette édition (interface, menus, cartes, démarrage). Retour au classique via le bouton soleil dans la barre du haut ou Paramètres → Apparence. La préférence est mémorisée sur l’appareil, sans modifier la régie ou le serveur. Le PDF garde son apparence d’origine.

## Installation
Avant d'installer : terminer toute régie active, vérifier que les modifications locales sont sauvegardées et que le dépôt est sur la branche destinée à publier.

```bash
cd ~/Bureau/Coordo-Flow
git status
git branch --show-current
unzip -o ~/Téléchargements/COORDO-Flow-V0.4.3-Traversee-Theme.zip -d .
node test-coherence.cjs &&
node test-live.cjs &&
node test-v042.cjs &&
node test-shared-v042.cjs &&
node test-v043.cjs
python3 -m http.server 8000
```

Ouvrir http://localhost:8000, importer le déroulé, vérifier les durées, créer une nouvelle régie de test, sélectionner les thèmes et vérifier l'écran de diffusion. Arrêter le serveur avec Ctrl+C.

Si tout est bon, publier depuis la branche prévue (main si c'est celle de GitHub Pages) :

```bash
git add index.html sw.js test-v043.cjs README-V043.md
git commit -m "V0.4.3 - Minuit et theme Traversee"
git push
```

Après publication : actualiser l'application sur chaque appareil et accepter la mise à jour si elle est proposée. Tester le lien distant sur deux appareils avant le culte. Ne pas mettre à jour l'application en cours de régie.

## Tests
Les quatre suites historiques et la nouvelle suite passent, y compris le choix de thème local sans changement du document ni de la régie. Le rendu visuel sur navigateur réel reste à vérifier. Les lignes extraites du PDF réel de la Traversée (16 étapes) et le JSON réel ont été comparés sur les horaires et les sections. L'import via PDF.js dans le navigateur, et la diffusion via le Supabase de production, restent à valider sur les appareils réels. En cas de difficulté d'import PDF, utiliser le JSON déjà préparé.
