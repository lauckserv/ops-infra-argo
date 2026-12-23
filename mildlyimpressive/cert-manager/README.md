# Certificates on int

Requests certificates from Let's Encrypt for `lauckserv.net`. It proves that we
own the domain with a temporary public DNS record in Cloudflare, so nothing has to
be reachable from the internet.

Certificates are public: anyone can look up the names in them. Apps therefore
share one certificate for `*.lauckserv.net` (see `../traefik`), which doesn't
reveal their names.

## Secret

In Vault, `kubernetes/cloudflare-lauckserv` with the field `api-token`. Create the
token in Cloudflare under **My Profile > API Tokens**, from the template **Edit
zone DNS**, for the zone `lauckserv.net` only and without an expiry date.

```bash
read -rsp 'Cloudflare API token: ' K && echo
printf %s "$K" | vault kv put -mount=kubernetes cloudflare-lauckserv api-token=-
unset K
```
