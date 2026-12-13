# TP Weekend Kubernetes

Nom : Islam BALI
Groupe : G35
Date : 13/12/2026

# Partie 1 - Questions

## 1. Pourquoi StatefulSet pour PostgreSQL ?

Pour garder les données et retrouver le même volume après la recréation du pod. Le StatefulSet permet aussi de garder un nom stable pour le pod.

## 2. Pourquoi les Sync Waves ?

Pour respecter l'ordre de déploiement.
PostgreSQL est déployé en wave 0 et Wiki.js en wave 1.

## 3. Pourquoi une synchronisation manuelle en production ?

Pour vérifier les changements avant de les appliquer.

Le SelfHeal corrige automatiquement les modifications manuelles, mais peut aussi annuler une modification faite pendant un dépannage.

## 4. Rollback ou git revert ?

Le rollback permet de revenir à une ancienne version déployée.
Git revert permet d'annuler un commit.

Je préfère git revert en staging pour garder Git comme référence.

## 5. Pourquoi les Secrets en dehors de Git ?

Pour ne pas exposer les mots de passe.

Les inconvénients sont la gestion manuelle et la perte des Secrets si le namespace est supprimé.

Deux solutions possibles : Sealed Secrets ou Vault avec External Secrets.

## 6. Pourquoi helm list est vide ?

Parce que Helm génère les manifests et Argo CD gère le déploiement sans utiliser helm install.

## 7. A quoi sert AppProject ?

Pour limiter les dépôts, les namespaces et les ressources autorisés.

Dans mon cas, seuls wiki-staging et wiki-prod sont autorisés.

J'ai testé la création d'une application dans le namespace default et Argo CD a refusé la création.

![Test AppProject](captures/Q7.png)

## 8. Pourquoi sauvegarder en dehors du cluster ?

Si le cluster est perdu, la sauvegarde peut aussi être perdue.

On peut utiliser un stockage S3 ou un autre serveur.

# Partie 2 - Incidents

## S1 - NetworkPolicy

J'ai activé la NetworkPolicy en staging.

Commandes :

```bash
kubectl get networkpolicy -n wiki-staging
kubectl get pods -n wiki-staging

kubectl run test-network -n wiki-staging \
--image=postgres:16-alpine \
--restart=Never --rm -it -- \
pg_isready -h wiki-staging-postgresql -p 5432 -t 5
```

Wiki.js pouvait accéder à PostgreSQL mais pas le pod de test.

Après vérification, je l'ai activée en production et j'ai passé le chart en version 0.2.0.

```bash
argocd app diff wiki-prod --core
argocd app sync wiki-prod --core
```

![Test NetworkPolicy](captures/S1.png)

## S2 - Mauvaise image

J'ai modifié le tag de l'image en staging avec la version 2.5-hotfix.

```bash
kubectl get pods -n wiki-staging
argocd app list --core
```

Le nouveau pod était en ImagePullBackOff.

![Erreur image](captures/S2.png)

J'ai remis le tag 2.5 dans Git et Argo CD a corrigé automatiquement le déploiement.

![Correction](captures/S2-correction.png)

## S3 - Modification manuelle

J'ai réduit le nombre de répliques en production à 1.

```bash
kubectl -n wiki-prod scale deploy wiki-prod --replicas=1
argocd app diff wiki-prod --core
```

Argo CD affichait OutOfSync.

![OutOfSync](captures/S3.png)

J'ai lancé une synchronisation manuelle.

```bash
argocd app sync wiki-prod --core
kubectl get pods -n wiki-prod
```

Les deux répliques sont revenues.

En staging, SelfHeal corrige automatiquement ce type de modification.

![Correction](captures/S3-correction.png)

## S4 - Sauvegarde et restauration

J'ai lancé une sauvegarde manuelle de PostgreSQL.

```bash
kubectl create job wiki-backup-manual \
--from=cronjob/wiki-prod-backup -n wiki-prod

kubectl logs -n wiki-prod job/wiki-backup-manual
```

J'ai vérifié que le fichier de sauvegarde était bien créé et valide.

![Sauvegarde](captures/S4-backup.png)

J'ai ensuite supprimé la page Procédure VPN.

![Suppression de la page](captures/S4-suppression.png)

J'ai arrêté temporairement les répliques Wiki.js en passant par Git et Argo CD.

J'ai récupéré le fichier SQL de la sauvegarde.

```bash
umask 077

kubectl exec -n wiki-prod backup-check -- \
gzip -dc /backup/wiki-20261213-141254.sql.gz \
> ~/wiki-restore.sql
```

J'ai restauré la base PostgreSQL et vérifié la présence de la page.

```bash
kubectl exec -n wiki-prod wiki-prod-postgresql-0 -- \
psql -U wiki -d wiki -c 'SELECT id, title FROM pages;'
```

J'ai remis les deux répliques et synchronisé la production.

La page Procédure VPN était de nouveau accessible.

![Page restauree](captures/S4.png)

![Etat Argo CD](captures/S4-argocd.png)

## S5 - Suppression du namespace

J'ai supprimé le namespace wiki-staging.

```bash
kubectl delete namespace wiki-staging
argocd app get wiki-staging --hard-refresh --core
```

Argo CD affichait Missing et OutOfSync.

![Erreur namespace](captures/S5-erreur.png)

J'ai recréé le socle et le Secret.

```bash
kubectl apply -f platform/namespaces.yaml

kubectl -n wiki-staging create secret generic wiki-db \
--from-literal=password="$(openssl rand -base64 24)"
```

Argo CD a redéployé automatiquement les ressources.

```bash
kubectl get pods,pvc -n wiki-staging
argocd app list --core
```

![Recreation du staging](captures/S5.png)

Les anciennes données étaient perdues car le PVC avait été supprimé.

J'ai réinstallé Wiki.js et la production est restée fonctionnelle.

# Conclusion

Ce TP m'a permis de mieux comprendre Helm, Kubernetes, Argo CD, GitOps et la gestion des incidents.
