
# TP Weekend Kubernetes

Nom : Islam BALI
Groupe : G35

## Questions

### 1. Pourquoi StatefulSet pour PostgreSQL ?
Pour garder les données et retrouver le même volume après la recréation du pod.

### 2. Pourquoi les Sync Waves ?
Pour démarrer PostgreSQL avant Wiki.js.

### 3. Pourquoi une synchronisation manuelle en production ?
Pour vérifier les changements avant de les appliquer.
Le SelfHeal corrige automatiquement les modifications manuelles, mais peut aussi annuler une modification faite pendant un dépannage.

### 4. Rollback ou git revert ?
Le rollback revient à une ancienne version déployée.
Git revert annule un commit.
Je préfère git revert en staging pour garder Git à jour.

### 5. Pourquoi les Secrets en dehors de Git ?
Pour ne pas exposer les mots de passe.
Les inconvénients sont la gestion manuelle et la perte des Secrets si le namespace est supprimé.
Solutions : Sealed Secrets ou Vault avec External Secrets.

### 6. Pourquoi helm list est vide ?
Parce que Helm génère les manifests et Argo CD gère le déploiement.

### 7. À quoi sert AppProject ?
Pour limiter les dépôts, les namespaces et les ressources autorisés.
Dans mon cas, seuls wiki-staging et wiki-prod sont autorisés.
J'ai testé la création d'une application dans le namespace default et Argo CD a refusé la création.

### 8. Pourquoi sauvegarder en dehors du cluster ?
Si le cluster est perdu, la sauvegarde peut aussi être perdue.
On peut utiliser S3 ou un autre serveur.

## Incidents

### S1 - NetworkPolicy
J'ai activé la NetworkPolicy en staging.
Wiki.js pouvait accéder à PostgreSQL mais pas le pod de test.
Après vérification, je l'ai activée en production.

### S2 - Mauvaise image
J'ai utilisé le tag 2.5-hotfix.
Le nouveau pod était en ImagePullBackOff.
J'ai remis le tag 2.5 et le staging est redevenu Healthy.

### S3 - Modification manuelle
J'ai réduit le nombre de répliques en production à 1.
Argo CD affichait OutOfSync.
Après une synchronisation manuelle, les deux répliques sont revenues.
En staging, SelfHeal corrige automatiquement les modifications.

### S4 - Sauvegarde et restauration
J'ai lancé une sauvegarde manuelle de PostgreSQL.
J'ai supprimé la page Procédure VPN.
J'ai arrêté temporairement Wiki.js et restauré la base.
La page était de nouveau accessible après le redémarrage.

### S5 - Suppression du namespace
J'ai supprimé le namespace wiki-staging.
Argo CD affichait Missing et OutOfSync.
J'ai recréé le namespace et le Secret.
Argo CD a redéployé les ressources automatiquement.
Les anciennes données étaient perdues.
