# Logs on int

Alloy runs on every node and sends the pod logs and the system journal to Loki. A
second, single Alloy sends the Kubernetes events. Loki keeps 14 days, on a 50 GB
volume. It has no size limit, so watch the alert for volumes that fill up
(`KubePersistentVolumeFillingUp`).

It shares the `monitoring` namespace with Grafana, which finds Loki through the
`loki-datasource` ConfigMap.

## Searching

In Grafana, under **Explore**, choose **Loki**:

```
{namespace="argocd"} |= "error"
{job="journal", unit="rke2-server.service"}
{job="events"} |= "Warning"
```

Logs that were written before this was deployed are only partly there: Alloy reads
the pod log files that still exist and 12 hours of the journal.
