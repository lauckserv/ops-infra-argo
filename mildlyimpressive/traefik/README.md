# Ingress on int

Traefik listens on 192.168.39.100 and is the default ingress class. HTTP is
redirected to HTTPS, and every ingress uses the certificate for `*.lauckserv.net`
unless it brings its own.

## Adding a name

1. Create an `Ingress` with the host. It needs no class, TLS section or
   annotations.
2. On the domain controller, add an A record for the name to 192.168.39.100.

The wildcard record of `lauckserv.net` still points to the old proxy
(192.168.222.254). A record for one name takes precedence over it, so apps move one
at a time. To go back, delete the record.
