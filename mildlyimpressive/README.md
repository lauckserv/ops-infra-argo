# mildlyimpressive

Argo CD for the new clusters. It runs on `int` and will also manage `dmz`. The
rest of this repository belongs to the old Argo CD (argo.lauckserv.net), which
doesn't read this folder.

- `argocd/`: the Argo CD chart and its values.
- `apps/`: everything Argo CD deploys. `root.yaml` watches this folder, so a file
  merged here is deployed, and a change to `argocd/` upgrades Argo CD itself.
- `apps/apps-int.yaml`: deploys the apps on `int`, one per folder in
  `mildlyimpressive/int` of `ops-cluster-production`. This repository only has
  Argo CD itself and the cluster tools.
- `app-backup/`: the nightly backup that every one of those apps gets.

## Installing it

Once per cluster, after this folder is on `main`. It needs `helm` and `kubectl`
on a machine that can reach 192.168.39.10.

1. Get a kubeconfig. On an `int` system node (192.168.39.11), run:

   ```bash
   sudo sed 's/127.0.0.1/192.168.39.10/' /etc/rancher/rke2/rke2.yaml
   ```

   Save the output as `~/.kube/int.yaml` on your machine. It gives full control
   of the cluster, so keep it out of git. Then:

   ```bash
   chmod 600 ~/.kube/int.yaml
   export KUBECONFIG=~/.kube/int.yaml
   kubectl get nodes   # the names must be those of the int cluster
   ```

2. Install Argo CD, from the root of this repository:

   ```bash
   helm repo add argo https://argoproj.github.io/argo-helm
   helm dependency build mildlyimpressive/argocd
   helm install argocd mildlyimpressive/argocd --namespace argocd --create-namespace --wait
   ```

3. Hand it over to git:

   ```bash
   kubectl apply -f mildlyimpressive/apps/
   kubectl -n argocd get applications
   ```

   After a few minutes, `root` and `argocd` are `Synced` and `Healthy`. From then
   on, change it through pull requests, not with `helm upgrade`.

## Order on a new cluster

Argo CD deploys every app at once, but some need another one first: several use the
resource types that `monitoring` installs, and secrets come through
`external-secrets`. Their syncs fail until the other app is there. By default Argo
CD gives up on a commit after 5 retries, about 2.5 minutes, so each app has a
`retry` policy that keeps trying for about 50 minutes. After that, press **Sync**.

To rebuild the whole cluster, follow `docs/rebuild-int.md` in
`mildly-impressive-infra`.

## Opening it

<https://argocd.lauckserv.net>. During the first install, before the ingress and
its certificate exist, use a port forward and open <http://localhost:8080>:

```bash
kubectl -n argocd port-forward svc/argocd-server 8080:80
```

The user is `admin`, with this password:

```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
```

Change it under **User Info**, then delete that secret.
