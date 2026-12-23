# Monitoring on int

Prometheus keeps 30 days of metrics, Grafana shows them, and Alertmanager sends
alerts:

| Severity | Goes to |
|---|---|
| `critical` | the Slack channel for urgent alerts |
| `warning` | the other Slack channel |
| `info` | nowhere; visible in Grafana |

An alert that always fires, `Watchdog`, pings an outside service every 5 minutes.
When the pings stop, because `int`, the host or the internet connection is down,
that service alerts.

The standard Kubernetes alerts come with the chart. Our own are in
`alerts/rules.yaml`: Vault, pod traffic between nodes, external-secrets and Argo
CD. After changing them, run `promtool test rules alerts/test.yaml`.

etcd and Cilium only serve their metrics because of `etcd-expose-metrics` and
`prometheus.enabled` in `tofu/modules/rke2` of `mildly-impressive-infra`. The
metrics of the scheduler, the controller manager and kube-proxy are not collected.

## Secrets

In Vault, before this is deployed:

| Path | Fields |
|---|---|
| `kubernetes/alertmanager-urls` | `slack-urgent`, `slack-other`, `heartbeat` |
| `kubernetes/grafana-admin` | `admin-user`, `admin-password` |

- **Slack:** create an app at <https://api.slack.com/apps>, turn on **Incoming
  Webhooks**, and add one webhook per channel.
- **Heartbeat:** create a check at <https://healthchecks.io> with a period of 5
  minutes and a grace time of 10, and use its ping URL. Have it alert by email or
  push, not only through Slack.

```bash
read -rsp 'Slack webhook, urgent: ' U && echo
read -rsp 'Slack webhook, other: ' O && echo
read -rsp 'Heartbeat URL: ' H && echo
jq -n --arg u "$U" --arg o "$O" --arg h "$H" \
  '{"slack-urgent": $u, "slack-other": $o, heartbeat: $h}' |
  vault kv put -mount=kubernetes alertmanager-urls -
unset U O H

openssl rand -base64 24 | tr -d '\n' |
  vault kv put -mount=kubernetes grafana-admin admin-user=admin admin-password=-
```

## Opening it

There is no ingress yet:

```bash
kubectl -n monitoring port-forward svc/monitoring-grafana 3000:80
vault kv get -mount=kubernetes -field=admin-password grafana-admin
```

Then open <http://localhost:3000> as `admin`.

## Testing the alerts

Sends one alert to each channel. They resolve by themselves after 5 minutes.

```bash
for severity in critical warning; do
  kubectl -n monitoring exec alertmanager-monitoring-alertmanager-0 -c alertmanager -- \
    amtool alert add "Test-$severity" severity=$severity \
    --annotation="description=\"Test of the $severity channel\"" \
    --alertmanager.url=http://localhost:9093
done
```
