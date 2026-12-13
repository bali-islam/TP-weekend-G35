# TP Weekend Kubernetes - G35

Nom : Islam BALI
Groupe : G35
Date : 13/12/2026

## 1. Objectif du TP

Le but de ce TP est de déployer Wiki.js avec PostgreSQL sur Kubernetes en utilisant Helm et Argo CD.

J'ai mis en place deux environnements :
- Staging : pour faire les tests.
- Production : pour utiliser l'application avec deux répliques.

## 2. Prérequis

- Un cluster Kubernetes fonctionnel
- kubectl
- Helm 4
- Argo CD et son CLI
- Ingress Nginx
- Une StorageClass par défaut
- Calico pour les NetworkPolicy

## 3. Récupération du projet

```bash
git clone https://github.com/bali-islam/TP-weekend-G35.git
cd TP-weekend-G35
```

## 4. Création des namespaces

```bash
kubectl apply -f platform/namespaces.yaml
```

Ce fichier permet de créer les deux namespaces avec les ResourceQuota et les LimitRange.

## 5. Création des Secrets

```bash
for ns in wiki-staging wiki-prod; do
  kubectl -n $ns create secret generic wiki-db \
  --from-literal=password="$(openssl rand -base64 24)"
done
```

Les mots de passe sont créés directement sur Kubernetes pour ne pas les mettre sur GitHub.

## 6. Vérification des charts Helm

```bash
helm lint charts/postgresql

helm dependency update charts/wiki-platform

helm lint charts/wiki-platform \
-f charts/wiki-platform/values-staging.yaml

helm lint charts/wiki-platform \
-f charts/wiki-platform/values-prod.yaml
```

## 7. Configuration d'Argo CD

```bash
kubectl apply -f argocd/appproject.yaml
kubectl apply -f argocd/applicationset.yaml

kubectl config set-context --current --namespace=argocd

argocd app list --core
```

Le staging se synchronise automatiquement.

Pour la production, je vérifie les changements avant de lancer la synchronisation.

```bash
argocd app diff wiki-prod --core
argocd app sync wiki-prod --core
```

Pour une première installation, je démarre Wiki.js en production avec une seule réplique dans values-prod.yaml pour éviter un conflit pendant l'initialisation de la base.

Après l'installation de Wiki.js, je remets replicaCount à 2, je fais un commit et un push, puis je synchronise la production avec Argo CD.

## 8. Vérification du déploiement

```bash
kubectl get pods,pvc -n wiki-staging
kubectl get pods,pvc -n wiki-prod
kubectl get ingress -n wiki-staging
kubectl get ingress -n wiki-prod
argocd app list --core
```

Les pods doivent être Running et les applications doivent être Synced et Healthy.

## 9. Accès aux applications

J'ai ajouté les lignes suivantes dans le fichier hosts de mon PC :

```
172.16.35.203 wiki-staging.tp.local
172.16.35.203 wiki.tp.local
```

Il faut être connecté au VPN pour accéder aux applications.

- Staging : http://wiki-staging.tp.local
- Production : http://wiki.tp.local

Il faut ensuite faire la première installation de Wiki.js depuis le navigateur.

## 10. Différence entre staging et production

| Configuration | Staging | Production |
|---|---|---|
| Répliques Wiki.js | 1 | 2 |
| HA | Non | Oui |
| Stockage PostgreSQL | 1Gi | 3Gi |
| Sauvegarde | Non | Oui |
| Synchronisation | Automatique | Manuelle |
| NetworkPolicy | Oui | Oui |

## 11. Les incidents réalisés

- S1 : Activation de la NetworkPolicy.
- S2 : Simulation d'une erreur avec une mauvaise image.
- S3 : Modification manuelle du nombre de répliques.
- S4 : Sauvegarde et restauration de PostgreSQL.
- S5 : Suppression et reconstruction du namespace staging.

Les explications des incidents sont dans le fichier REPONSES.md.

## 12. Conclusion

Ce TP m'a permis de pratiquer Helm, Kubernetes et Argo CD ensemble. J'ai aussi appris à gérer deux environnements, sécuriser les accès à PostgreSQL et restaurer les données après un incident.

