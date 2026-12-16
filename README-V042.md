# COORDO Flow V0.4.2 — Synchronisation & stabilité

Correctif préparé sur la base de l'index GitHub `main` (blob `c4e4216d5c23e0a2e6eb2e993b4be6196b354b63`). Il ne modifie pas la V0.5. Le ZIP de mise à jour ne remplace ni `public-config.js`, ni les données Supabase, ni les assets existants.

## Installation sur le dépôt existant (hors culte)

1. Sauvegarder le déroulé en JSON depuis Documents. Fermer toute session Live de l'ancienne version. Conserver le dépôt existant et ses fichiers de configuration.
2. Dans le projet Supabase existant : SQL Editor → New query → coller le contenu de `migration-v042.sql` → Run. Cette migration est additionnelle ; ne pas supprimer ni recréer les tables existantes. Elle doit être exécutée **avant** de déployer le nouvel index. En cas d'erreur, ne pas déployer.
3. Dans le clone local de `coordo-flow`, partir de `main` à jour et créer la branche `v0.4.2-live-sync`. Extraire le ZIP de mise à jour à la racine du clone, en conservant `public-config.js`.
4. Lancer les quatre tests :
   ```bash
   node test-coherence.cjs && node test-live.cjs && node test-v042.cjs && node test-shared-v042.cjs
   ```
5. Tester sur une branche/environnement de préproduction avant fusion dans `main`. Vérifier notamment la migration avec de vrais comptes membres, un iPhone de Grace et un écran de salle. Ne pas lancer un test dans une régie de production active : la régie est unique par projet Supabase.
6. Après validation, fusionner. GitHub Actions publiera le nouveau service worker (`coordo-flow-shell-v042`) et les appareils pourront actualiser COORDO Flow hors session Live.

## Fonctionnement

- **Version :** Déroulé → bouton paramètres (engrenage) → Numéro de version. V0 à V10 ou autre numéro, ou « Aucune version ». L'original du PDF importé est conservé si disponible. Pour un PDF importé avec une version antérieure de l'application, choisir son nom dans le champ facultatif. Le numéro visible n'augmente plus automatiquement ; le compteur de révisions techniques reste indépendant et permet les contrôles de concurrence.
- **Déroulé partagé :** vérification du serveur toutes les 5 s lorsque connecté. Une nouvelle révision déclenche un bandeau (Actualiser / Conserver). Avant adoption : aperçu des différences et avertissement. En conservant l'ancienne révision, on garde sa copie locale ; la publication d'une modification concurrente exige de résoudre le conflit. Une sauvegarde de la copie locale avant actualisation est conservée dans le stockage local du navigateur (dernière actualisation uniquement), mais il n'y a pas de retour direct dans l'interface. L'historique normal reste disponible.
- **Régie partagée :** le premier responsable qui crée la session depuis un appareil connecté en devient l'opérateur. Les autres appareils authentifiés découvrent la session automatiquement et la suivent en lecture seule (interrogation toutes les 1,5 s). Les commandes d'un autre appareil sont refusées côté serveur. Un seul appareil pilote le chrono ; pas de transfert de contrôle inter-appareils dans cette version.
- **Actualisation Live :** le responsable peut adopter le nouveau déroulé, puis cliquer sur « Actualiser la régie ». L'application préserve les séquences réalisées, la séquence en cours, le temps écoulé et les imprévus encore à jouer. Une modification de durée de la séquence en cours ajuste le temps restant de la différence. Les nouvelles étapes futures sont prises en compte. Si la séquence active a disparu, appartient à un autre culte, ou ne peut pas être identifiée (PDF réimporté avec de nouveaux identifiants), l'actualisation est bloquée plutôt que de réinitialiser le chrono. Attendre la transition ou préparer une nouvelle session selon le cas.
- **Diffusion :** la salle conserve son identifiant, son lien, son QR et son état dans Supabase et le navigateur. Les dates limites absolues permettent au chrono de continuer après un changement de page, une mise en veille ou un rechargement. Les transitions automatiques nécessitent encore un appareil opérateur actif (une suspension iOS peut retarder la transition) ; pas de promesse de moteur autonome en arrière-plan. Après 12 h sans publication, la salle expire. Si le navigateur est effacé ou l'appareil est perdu, la reprise par un autre opérateur n'est pas encore automatisée. Les messages et impulsions publiques utilisent toujours la projection minimale existante ; l'état détaillé est accessible aux seuls membres autorisés.
- **Compatibilité iOS :** fallback pour `AbortSignal.timeout`, `Array.at`, mode plein écran facultatif, PDF.js legacy, instructions Safari (l'installation PWA n'est pas obligatoire). Compatibilité exacte à confirmer sur l'iPhone concerné, selon modèle, iOS et Safari. Le message « iOS 18 » n'a pas été reproduit.

## Validation

Quatre suites JavaScript locales passent (Node 22), dont tests à deux contextes avec un serveur simulé. Le navigateur de test n'a pas pu accéder au serveur HTTP local (restriction de l'environnement). La migration SQL n'a pas été exécutée contre le projet réel, les appels Supabase réels et Safari/iOS ne sont pas validés. Ce paquet est une candidate à la mise à jour, pas une version déjà déployée.

Checklist terrain :
- [ ] Deux appareils connectés au même projet découvrent la même session, avec le même chrono (écart visé < 2 s), et un seul est opérateur.
- [ ] Pause, reprise, +1 min, passage de séquence et QR distant.
- [ ] Quitter la page / revenir, verrouiller puis déverrouiller, recharger : même session et QR.
- [ ] Modifier le déroulé depuis un second compte, conserver sur l'un, actualiser sur l'autre, vérifier le bandeau, les différences et la confirmation.
- [ ] Actualiser la régie en cours : aucun reset, temps écoulé préservé, étapes futures mises à jour.
- [ ] Vérifier V0, V1, aucune version, nom original exact et export PDF.
- [ ] Vérifier iOS de Grace : site Safari, ajout à l'écran d'accueil, PDF et chrono.
- [ ] Fermer la diffusion : disparition de la session distante sur les autres appareils.
