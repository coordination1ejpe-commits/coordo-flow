# COORDO Flow V0.4 — Welcome Edition

Mise à jour de la V0.3.2 validée sur le terrain. Conserve les identifiants de stockage local et la base Supabase existante. Aucune migration SQL.

## Mise à jour du dépôt existant
Copier `index.html`, `sw.js`, `public-config.js`, `configure-public.cjs`, `test-live.cjs`, `README-V04.md` et `.github/workflows/pages.yml` dans le dossier du dépôt existant (ne pas remplacer `.git`). Depuis ce dossier : `node configure-public.cjs` puis `node test-coherence.cjs && node test-live.cjs`. La configuration publique est facultative mais recommandée. Ne jamais utiliser une clé secrète ou service_role. `git add index.html sw.js public-config.js configure-public.cjs test-live.cjs README-V04.md .github/workflows/pages.yml`, puis commit et push sur main.

## Accueil et installation
Nouveaux utilisateurs : accueil avec email et mot de passe si le serveur est préconfiguré, ou collage de la configuration publique. Les utilisateurs existants conservent leurs données et leur session si valide. Paramètres : installation, configuration rapide, partage des paramètres publics, tutoriel et mises à jour. Le mot de passe n'est ni inclus dans le texte partagé ni enregistré par ce nouveau module. Les jetons de session de la V0.3.2 restent stockés localement.

Le bouton Installer utilise le dialogue natif si le navigateur le fournit, sinon affiche les instructions. Le tutoriel comporte cinq étapes et peut être relancé. L'écran d'accueil de démarrage est un écran interne, pas une personnalisation du splash système iOS.

Le service worker laisse une nouvelle version en attente et propose de l'appliquer. La commande de mise à jour refuse de recharger la régie si une session démarrée n'est pas terminée. Fermer tous les onglets peut permettre l'activation naturelle du service worker ; éviter toute mise à jour ou fermeture pendant un culte. La diffusion ne présente pas les notifications d'accueil.

Tests automatisés : cohérence, moteur Live, format horaire et parseur de configuration. L'installation native, la détection de mise à jour, la restauration de session et la diffusion distante doivent être testées sur appareils réels après déploiement.
