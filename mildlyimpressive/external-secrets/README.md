# external-secrets on int

Copies secrets from Vault (`kubernetes/`) into the cluster through the
`vault-backend` ClusterSecretStore. It logs in with short-lived tokens that `int`
signs, and Vault checks them with the public key of `int`. The access is read-only.

## Setting up Vault

Once, and again after a full rebuild of `int`, because that creates a new key.

1. On `intsys01`, print the public key that verifies the tokens, and save it as
   `int.pub` where you run the `vault` command:

   ```bash
   sudo openssl pkey -in /var/lib/rancher/rke2/server/tls/service.key -pubout
   ```

2. With a Vault token that may manage auth methods and policies:

   ```bash
   export VAULT_ADDR=https://vault.lauckserv.net
   vault login

   vault auth enable -path=jwt-int jwt   # only the first time
   vault write auth/jwt-int/config jwt_validation_pubkeys=@int.pub

   vault policy write int-external-secrets - <<'EOF'
   path "kubernetes/data/*" {
     capabilities = ["read"]
   }
   path "kubernetes/metadata/*" {
     capabilities = ["read", "list"]
   }
   EOF

   vault write auth/jwt-int/role/external-secrets \
     role_type=jwt \
     user_claim=sub \
     bound_audiences=vault \
     bound_subject=system:serviceaccount:external-secrets:vault-auth \
     token_policies=int-external-secrets \
     token_ttl=10m
   ```

## Checking it

```bash
kubectl get clustersecretstore vault-backend   # Ready is True
```
