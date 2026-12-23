# Backups of the apps on int

Every app gets this chart from the ApplicationSet `apps-int`. K8up backs up all volumes
in the app's namespace at 1:00, to the Synology. From there they are copied to
Backblaze B2. The server side is in `backup/` of `mildly-impressive-infra`.

- **Leave out a volume** with the annotation `k8up.io/backup: "false"` on its claim.
- **Databases need a dump as well.** Copying the files of a running database can give a
  broken copy. Put a command that writes a dump to its output on the pod:

  ```yaml
  annotations:
    k8up.io/backupcommand: sh -c 'mariadb-dump --single-transaction -u root -p"$MARIADB_ROOT_PASSWORD" --all-databases'
    k8up.io/file-extension: .sql
  ```

  The dump is a backup of its own, with the name `/<namespace>-<container>.sql`.

The secret comes from Vault, `kubernetes/backup-int`.

## Making a backup now

```bash
app=spoolman
kubectl -n $app get schedule nightly -o json | jq '{
  apiVersion: "k8up.io/v1", kind: "Backup", metadata: {generateName: "manual-"},
  spec: {backend: .spec.backend, podSecurityContext: .spec.podSecurityContext}}' |
  kubectl -n $app create -f -
kubectl -n $app get backups,jobs
```

It worked when all of its jobs are `Complete`.

## Restoring an app

Everything written since the backup is lost. For an app with a dump, see also the
README of the app.

1. Find the backup. `Paths` is `/data/<claim>` for a volume:

   ```bash
   app=spoolman
   ./restic.sh $app snapshots --host $app
   ```

2. Pause Argo CD for this app, and stop it:

   ```bash
   kubectl -n argocd annotate application $app argocd.argoproj.io/skip-reconcile=true
   kubectl -n $app scale deployment,statefulset --all --replicas=0
   kubectl -n $app get pods   # wait until the app's pods are gone
   ```

3. Restore the volume. This also removes files that are not in the backup.

   ```bash
   claim=spoolman
   snapshot=<ID from step 1>
   kubectl -n $app get schedule nightly -o json | jq --arg c "$claim" --arg s "$snapshot" '{
     apiVersion: "k8up.io/v1", kind: "Restore", metadata: {name: ("restore-" + $s)},
     spec: {backend: .spec.backend, podSecurityContext: .spec.podSecurityContext,
            snapshot: $s, delete: true, restoreMethod: {folder: {claimName: $c}}}}' |
     kubectl -n $app create -f -
   kubectl -n $app wait --for=condition=complete job/restore-restore-$snapshot --timeout=30m
   ```

4. Let Argo CD start the app again:

   ```bash
   kubectl -n argocd annotate application $app argocd.argoproj.io/skip-reconcile-
   kubectl -n $app get pods -w
   ```

Try this once in a while with an app that doesn't matter much.
