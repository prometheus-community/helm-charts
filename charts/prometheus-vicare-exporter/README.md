# Prometheus ViCare Exporter

- **Source:** <https://github.com/monotek/vicare-exporter>

The [vicare-exporter](https://github.com/monotek/vicare-exporter) exports the metrics of Viessmann heating systems
(boilers, heat pumps, radiator thermostats, room controls) from the ViCare API for consumption by Prometheus.

## Prerequisites

- A client in the [Viessmann developer portal](https://app.developer.viessmann-climatesolutions.com/) with
  reCAPTCHA disabled and the redirect URI `vicare://oauth-callback/everest`, see the
  [setup guide](https://github.com/monotek/vicare-exporter/blob/main/docs/viessmann-portal.md)

## Usage

The chart is distributed as an [OCI Artifact](https://helm.sh/docs/topics/registries/) as well as via a traditional [Helm Repository](https://helm.sh/docs/topics/chart_repository/).

- OCI Artifact: `oci://ghcr.io/prometheus-community/charts/prometheus-vicare-exporter`
- Helm Repository: `https://prometheus-community.github.io/helm-charts` with chart `prometheus-vicare-exporter`

The installation instructions use the OCI registry. Refer to the [`helm repo`](https://helm.sh/docs/helm/helm_repo/) command documentation for information on installing charts via the traditional repository.

### Install Chart

```console
helm install [RELEASE_NAME] oci://ghcr.io/prometheus-community/charts/prometheus-vicare-exporter \
  --set credentials.clientId=[CLIENT_ID] \
  --set credentials.username=[EMAIL] \
  --set credentials.password=[PASSWORD]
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
helm upgrade [RELEASE_NAME] oci://ghcr.io/prometheus-community/charts/prometheus-vicare-exporter --install
```

_See [`helm upgrade`](https://helm.sh/docs/helm/helm_upgrade/) for command documentation._

#### To 0.3.0

The chart now runs version 1.0.0 of the exporter, which always prefixes the metrics with `vicare_`. The
`config.metricPrefix` value is removed. With the default `config.metricPrefix=true`, nothing changes. If you set
`config.metricPrefix=false`, update your queries, alerts and dashboards to the `vicare_` names, e.g.
`heating_burners_active` becomes `vicare_heating_burners_active`.

If you keep the token file on a volume with `VICARE_TOKEN_FILE`, the exporter can't read the token of the previous
version: it logs in once and replaces the file.

#### To 0.2.0

The chart now sets `VICARE_METRIC_PREFIX=true`, so all metrics start with `vicare_`, e.g. `heating_burners_active`
becomes `vicare_heating_burners_active`. Update your queries, alerts and dashboards, or set
`config.metricPrefix=false` to keep the old names (removed in 0.3.0). `vicare_up` and `vicare_device_up` don't change.

## Configuration

See [Customizing the Chart Before Installing](https://helm.sh/docs/intro/using_helm/#customizing-the-chart-before-installing). To see all configurable options with detailed comments, visit the chart's [values.yaml](./values.yaml), or run these configuration commands:

```console
helm show values oci://ghcr.io/prometheus-community/charts/prometheus-vicare-exporter
```

### Credentials

The exporter logs in with the email and password of the **Viessmann developer portal**, which can differ from the
ViCare app login. Set them in `credentials`, or put them into an existing secret:

```console
kubectl create secret generic vicare \
  --from-literal=client-id=[CLIENT_ID] \
  --from-literal=username=[EMAIL] \
  --from-literal=password=[PASSWORD]
```

```yaml
credentials:
  existingSecret: vicare
```

Use `credentials.existingSecretKeys` if the secret has other keys.

A failed login doesn't stop the exporter: it reports `vicare_up 0`, logs the cause and tries again after
`config.pollInterval` seconds. `vicare_device_up` reports each device separately, so one failing device shows as
`vicare_device_up 0` while the others keep their metrics.

### Room and device names

The ViCare API doesn't return the names of rooms and devices set in the ViCare app. Map them to get `room_name` and
`device_name` labels:

```yaml
config:
  deviceNames:
    zigbee-0000000000000001: Kitchen radiator
    zigbee-0000000000000002: Office radiator
  roomNames:
    "1": Bedroom
    "9": Living room
```

IDs and names must not be empty, IDs must not contain commas or `=` and names must not contain commas. The
[exporter documentation](https://github.com/monotek/vicare-exporter/blob/main/docs/configuration.md#names) explains
how to find the IDs. Other exporter settings can be passed with `extraEnv`.

### Grafana dashboard

The exporter comes with an
[example Grafana dashboard](https://github.com/monotek/vicare-exporter/blob/main/dashboards/vicare.json) for rooms,
thermostats, boiler and energy. The
[dashboard documentation](https://github.com/monotek/vicare-exporter/blob/main/docs/grafana.md) explains its panels
and how to import it, e.g. with the Grafana sidecar of kube-prometheus-stack.
