# Prometheus Google Health Exporter

- **Source:** <https://github.com/monotek/google-health-connect-exporter>

The [google-health-connect-exporter](https://github.com/monotek/google-health-connect-exporter) exports health data
from the [Google Health API](https://developers.google.com/health) for consumption by Prometheus: heart rate, HRV,
SpO2, sleep, weight, steps, workouts, nutrition and about 30 more data types, from any device or app that syncs to
Health Connect and the Google Health app. It polls the API in the background and serves the last result, so scrapes
never call Google.

## Prerequisites

- A Google Cloud project with the Google Health API enabled, an OAuth client and a refresh token from the exporter's
  one-time login, see [OAuth client and refresh token](#oauth-client-and-refresh-token)

## Usage

The chart is distributed as an [OCI Artifact](https://helm.sh/docs/topics/registries/) as well as via a traditional [Helm Repository](https://helm.sh/docs/topics/chart_repository/).

- OCI Artifact: `oci://ghcr.io/prometheus-community/charts/prometheus-google-health-exporter`
- Helm Repository: `https://prometheus-community.github.io/helm-charts` with chart `prometheus-google-health-exporter`

The installation instructions use the OCI registry. Refer to the [`helm repo`](https://helm.sh/docs/helm/helm_repo/) command documentation for information on installing charts via the traditional repository.

### Install Chart

```console
helm install [RELEASE_NAME] oci://ghcr.io/prometheus-community/charts/prometheus-google-health-exporter \
  --set credentials.clientId=[CLIENT_ID] \
  --set credentials.clientSecret=[CLIENT_SECRET] \
  --set credentials.refreshToken=[REFRESH_TOKEN]
```

_See [configuration](#configuration) below._

_See [`helm install`](https://helm.sh/docs/helm/helm_install/) for command documentation._

### Uninstall Chart

```console
helm uninstall [RELEASE_NAME]
```

This removes all the Kubernetes components associated with the chart and deletes the release.

_See [`helm uninstall`](https://helm.sh/docs/helm/helm_uninstall/) for command documentation._

### Upgrading Chart

```console
helm upgrade [RELEASE_NAME] oci://ghcr.io/prometheus-community/charts/prometheus-google-health-exporter --install
```

_See [`helm upgrade`](https://helm.sh/docs/helm/helm_upgrade/) for command documentation._

## OAuth client and refresh token

The Google Health API serves personal health data only with OAuth user consent; API keys and service accounts don't
work. The exporter needs an OAuth client and a refresh token, which you get once on a machine with a browser.
[Google Cloud setup](https://github.com/monotek/google-health-connect-exporter/blob/main/docs/google-cloud-setup.md)
describes every step.

1. Create a Google Cloud project, enable the Google Health API, configure the consent screen (user type External, your
   account as test user) and create an OAuth client of type **Desktop app**.
2. Set the publishing status of the app to **In production**. In Testing, Google lets refresh tokens expire after
   7 days and the exporter fails with `invalid_grant` until you log in again. Google classifies all Google Health
   API scopes as restricted, but caps unverified apps at 100 users in Testing and in production, so a published,
   unverified app works for personal use after clicking through the "unverified app" warning. If Google still
   demands a verification review before publishing, stay in Testing and log in weekly: for restricted scopes the
   review includes a privacy and security assessment and a yearly re-verification.
3. Run the login on your laptop with the same `DATA_TYPES` as `config.dataTypes`, it requests only the scopes these
   data types need. On Linux with the image, elsewhere with a release binary (`google-health-exporter login`):

   ```console
   mkdir -p data
   docker run --rm -it --network host --user "$(id -u)" -v "$PWD/data:/data" \
     -e GOOGLE_CLIENT_ID -e GOOGLE_CLIENT_SECRET -e DATA_TYPES \
     ghcr.io/monotek/google-health-connect-exporter login
   jq -r .refresh_token data/token.json
   ```

The login is the only step with an OAuth redirect, and it goes to the loopback address of the machine that runs it
(`http://127.0.0.1:8085/callback`). Google allows loopback redirects for Desktop clients, also in production, and
for Web application clients that register exactly this redirect URI. The exporter in the cluster only exchanges the
refresh token for access tokens and receives no callbacks, so it needs no domain, Ingress or Gateway route. The consent
in the browser is always a manual step: Google offers no service account or domain-wide delegation for the health data
of a personal account.

In production the refresh token doesn't expire by itself. Log in again and update the refresh token when the cases
below occur. With `credentials.refreshToken`, `helm upgrade` restarts the exporter with the new token. With
`credentials.existingSecret`, the pod reads the secret only at its start: restart it after updating the secret with
`kubectl rollout restart deployment/[DEPLOYMENT_NAME]`, using the name from the notes `helm install` prints.

- you revoke the app's access in your Google account;
- you add data types to `config.dataTypes` that need a scope you haven't granted yet: until then their polls fail and
  `google_health_query_success` is 0;
- the account has more than 100 refresh tokens for the same OAuth client: every login creates one, and Google
  silently invalidates the oldest.

## Configuration

See [Customizing the Chart Before Installing](https://helm.sh/docs/intro/using_helm/#customizing-the-chart-before-installing). To see all configurable options with detailed comments, visit the chart's [values.yaml](./values.yaml), or run these configuration commands:

```console
helm show values oci://ghcr.io/prometheus-community/charts/prometheus-google-health-exporter
```

### Credentials

Set the OAuth client and refresh token in `credentials`, or put them into an existing secret, e.g. one created by the
External Secrets Operator or Sealed Secrets:

```console
kubectl create secret generic google-health \
  --from-literal=client-id=[CLIENT_ID] \
  --from-literal=client-secret=[CLIENT_SECRET] \
  --from-literal=refresh-token=[REFRESH_TOKEN]
```

```yaml
credentials:
  existingSecret: google-health
```

Use `credentials.existingSecretKeys` if the secret has other keys, e.g. a secret written for the exporter's own
Kubernetes example:

```yaml
credentials:
  existingSecret: google-health-exporter
  existingSecretKeys:
    clientId: GOOGLE_CLIENT_ID
    clientSecret: GOOGLE_CLIENT_SECRET
    refreshToken: GOOGLE_REFRESH_TOKEN
```

Other environment variables, also from other secrets, can be passed with `extraEnv` and `extraEnvFrom`.

A failed poll doesn't stop the exporter: it logs the error from the API, sets `google_health_query_success` to 0 and tries
again after `config.pollInterval`.

### Polling

The exporter queries the API every `config.pollInterval` (5 minutes by default) with one request per data type, and
serves the last result in between. Google allows 300 requests per user and minute, so even 1 minute with all data types
stays below the limit. Keep `replicaCount` at 1: every replica polls on its own. Set `config.dataTypes` to the data
types your devices record, and `config.timezone` to the time zone that defines "today" for the `*_today` metrics.

### Securing /metrics

`/metrics` has no authentication and serves health data to anyone who can reach the port. Keep the service type
`ClusterIP`, don't expose it with an Ingress or a Gateway route, and allow only Prometheus with a NetworkPolicy, see
[Securing /metrics](https://github.com/monotek/google-health-connect-exporter/blob/main/docs/deployment.md#securing-metrics).

### Metrics

Metrics start with `google_health_`. The
[exporter documentation](https://github.com/monotek/google-health-connect-exporter/blob/main/docs/configuration.md#metrics)
lists all metrics, and has example alerts and a Grafana dashboard.
