# Prometheus Anker Solix Exporter

- **Source:** <https://gitlab.com/oroessner/anker-solix-prom-exporter>

The [anker-solix-prom-exporter](https://gitlab.com/oroessner/anker-solix-prom-exporter) exports the metrics of Anker
Solix systems (Solarbank, inverters, smart plugs and smart meters) from the Anker Solix Cloud for consumption by
Prometheus: PV, battery, home load and grid power, state of charge, energy totals, Wi-Fi and device status. It uses the
[Anker Solix API client](https://github.com/thomluther/anker-solix-api) by thomluther.

## Prerequisites

- An Anker account with email and password that owns the Solix system, see
  [Access to the Anker Solix API](#access-to-the-anker-solix-api)

## Usage

The chart is distributed as an [OCI Artifact](https://helm.sh/docs/topics/registries/) as well as via a traditional [Helm Repository](https://helm.sh/docs/topics/chart_repository/).

- OCI Artifact: `oci://ghcr.io/prometheus-community/charts/prometheus-anker-solix-exporter`
- Helm Repository: `https://prometheus-community.github.io/helm-charts` with chart `prometheus-anker-solix-exporter`

The installation instructions use the OCI registry. Refer to the [`helm repo`](https://helm.sh/docs/helm/helm_repo/) command documentation for information on installing charts via the traditional repository.

### Install Chart

```console
helm install [RELEASE_NAME] oci://ghcr.io/prometheus-community/charts/prometheus-anker-solix-exporter \
  --set credentials.username=[EMAIL] \
  --set credentials.password=[PASSWORD] \
  --set config.country=[COUNTRY_CODE]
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
helm upgrade [RELEASE_NAME] oci://ghcr.io/prometheus-community/charts/prometheus-anker-solix-exporter --install
```

_See [`helm upgrade`](https://helm.sh/docs/helm/helm_upgrade/) for command documentation._

## Access to the Anker Solix API

Anker has no public API, developer portal or API keys. The exporter uses the cloud API of the Anker app and logs in
like the app does, with the email and password of an Anker account and the country of that account.

1. **Use an account with email and password.** Use the email and password you log in with in the Anker app. The
   exporter supports only this login: it needs no Google or other third-party credentials, and it can't log in with
   them. If you don't have such an account yet, sign up with your email address in the Anker app and add your system
   to it.
2. **Use the account that owns the system.** You can share a system in the Anker app with other accounts as members,
   but a member account only gets the system overview: the API refuses device details to it, so most `anker_device_*`
   metrics are missing.
3. **Use the account in the app and the exporter at the same time.** Since version 3.10 of the Anker app (end of
   July 2025), an account can be logged in on several clients in parallel. With older app versions, each login logs
   out the other clients; there, create a second account, share the system with it and use that account for the
   exporter, with the limits of a member account.
4. **Set the country** to the two-letter code (ISO 3166-1 alpha-2, e.g. `DE`, `AT`, `US`) of the country selected
   for the account. It decides whether the client talks to the EU or the COM cloud server. With a wrong country, the
   login can succeed while no system and no `anker_*` metrics show up. Avoid switching the country of the account:
   devices added while connected to different servers end up split across them.
5. **Check the login.** The exporter logs `Authentication: OK` and serves `anker_site_*` and `anker_device_*` metrics
   after its first fetch. A wrong email or password shows as `Email address or password incorrect` in the log. The
   notes printed by `helm install` show the commands to read the log and the metrics.

The exporter caches its login token in `/tmp`, an `emptyDir`, and logs in again after a restart.

## Configuration

See [Customizing the Chart Before Installing](https://helm.sh/docs/intro/using_helm/#customizing-the-chart-before-installing). To see all configurable options with detailed comments, visit the chart's [values.yaml](./values.yaml), or run these configuration commands:

```console
helm show values oci://ghcr.io/prometheus-community/charts/prometheus-anker-solix-exporter
```

### Credentials

Set the login in `credentials`, or put it into an existing secret, e.g. one created by the External Secrets Operator
or Sealed Secrets:

```console
kubectl create secret generic anker-solix \
  --from-literal=username=[EMAIL] \
  --from-literal=password=[PASSWORD]
```

```yaml
config:
  country: DE
credentials:
  existingSecret: anker-solix
```

Use `credentials.existingSecretKeys` if the secret has other keys. The country isn't secret and is always set in
`config.country`. Other environment variables, also from other
secrets, can be passed with `extraEnv` and `extraEnvFrom`.

A failed login doesn't stop the exporter: it logs the cause and tries again after `config.pollInterval` seconds. Until
then it serves only its own `python_*` and `process_*` metrics.

### Poll interval

The exporter fetches all values from the Anker Solix Cloud every `config.pollInterval` seconds (60 by default) and
serves the cached values in between, so scraping more often than that doesn't give newer data. Each fetch sends several
requests to the cloud; keep the interval at a minute or more to avoid being rate limited.

### Metrics

All metrics are gauges. Site metrics (`anker_site_*`) have the labels `site_id` and `site_name`, device metrics
(`anker_device_*`) have `device_sn`, `site_id`, `type` and `name`. The
[exporter documentation](https://gitlab.com/oroessner/anker-solix-prom-exporter/-/blob/main/README.md#metrics) lists all
metrics.
