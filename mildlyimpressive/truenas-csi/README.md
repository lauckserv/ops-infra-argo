# TrueNAS storage on int

Each PersistentVolumeClaim gets its own virtual disk on the TrueNAS, in the
dataset `ssd/k8s-int`, connected over iSCSI. `truenas-iscsi` is the default
storage class. A volume can be used on one node at a time.

## On the TrueNAS

- An address in the `int` network (192.168.39.5), with an iSCSI portal on it. The
  iSCSI service starts automatically. The driver creates targets and extents.
- The dataset `k8s-int`, directly under the pool.
- The user `k8s-int-csi`, in a group with only these roles: `POOL_READ`,
  `DATASET_WRITE`, `SNAPSHOT_READ` and `SHARING_ISCSI_WRITE`.
- Its API key is in Vault, in `kubernetes/truenas-csi` under `api-key`. After
  changing it, wait for the secret to update (up to an hour) and restart the
  driver:

  ```bash
  kubectl -n truenas-csi rollout restart deployment,daemonset
  ```

## Deleting a volume

The key can't delete datasets, so deleting a claim keeps its data. To remove it
for good:

1. Note the volume's name (`pvc-...`) and delete it: `kubectl delete pv <name>`.
2. In TrueNAS, under the iSCSI shares, delete its target and extent.
3. Delete `ssd/k8s-int/<name>`. Check the name: this can't be undone.

## Testing it

Writes a file on one worker and reads it on the other:

```bash
cd mildlyimpressive/truenas-csi/test
kubectl apply -f 1-write.yaml
kubectl -n storage-test wait --for=condition=complete job/write --timeout=3m
kubectl apply -f 2-read.yaml
kubectl -n storage-test wait --for=condition=complete job/read --timeout=5m
kubectl -n storage-test logs job/read   # written on intwkr01
kubectl get pv | grep storage-test      # the volume to remove afterwards
kubectl delete namespace storage-test
```

Then remove the volume as described above.
