#!/usr/bin/env bash
# Runs restic on the backups of int, in a temporary pod in an app's namespace.
#
# Usage: restic.sh <app> <restic arguments...>
#   restic.sh spoolman snapshots --host spoolman
#   restic.sh spoolman dump latest --host spoolman --path /file /file > file
set -euo pipefail

if (($# < 2)); then
  sed -n '2,6s/^# \{0,1\}//p' "$0"
  exit 2
fi
app=$1
shift
pod=restic-$$

trap 'kubectl -n "$app" delete pod "$pod" --wait=false >/dev/null' EXIT
kubectl -n "$app" apply -f - >/dev/null <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: $pod
spec:
  restartPolicy: Never
  automountServiceAccountToken: false
  containers:
    - name: restic
      # The version that makes the backups: the appVersion in ../k8up.
      image: ghcr.io/k8up-io/k8up:v2.16.1
      command: [sleep, "3600"]
      env:
        - name: RESTIC_CACHE_DIR
          value: /tmp/cache
        - name: RESTIC_PASSWORD
          valueFrom: {secretKeyRef: {name: backup, key: repo-password}}
        - name: SERVER_USER
          valueFrom: {secretKeyRef: {name: backup, key: server-user}}
        - name: SERVER_PASSWORD
          valueFrom: {secretKeyRef: {name: backup, key: server-password}}
        - name: RESTIC_REPOSITORY
          value: rest:https://\$(SERVER_USER):\$(SERVER_PASSWORD)@backup.lauckserv.net/int/
EOF
kubectl -n "$app" wait --for=condition=Ready "pod/$pod" --timeout=2m >/dev/null
kubectl -n "$app" exec "$pod" -- restic "$@"
