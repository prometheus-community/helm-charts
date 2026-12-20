# Prometheus Node Exporter

Prometheus exporter for hardware and OS metrics exposed by *NIX kernels, written in Go with pluggable metric collectors.

This chart bootstraps a Prometheus [Node Exporter](http://github.com/prometheus/node_exporter) daemonset on a [Kubernetes](http://kubernetes.io) cluster using the [Helm](https://helm.sh) package manager.

## Usage

The chart is distributed as an [OCI Artifact](https://helm.sh/docs/topics/registries/) as well as via a traditional [Helm Repository](https://helm.sh/docs/topics/chart_repository/).

- OCI Artifact: `oci://ghcr.io/prometheus-community/charts/prometheus-node-exporter`
- Helm Repository: `https://prometheus-community.github.io/helm-charts` with chart `prometheus-node-exporter`

The installation instructions use the OCI registry. Refer to the [`helm repo`]([`helm repo`](https://helm.sh/docs/helm/helm_repo/)) command documentation for information on installing charts via the traditional repository.

### Install Chart

```console
helm install [RELEASE_NAME] oci://ghcr.io/prometheus-community/charts/prometheus-node-exporter
```

_See [configuration](#configuring) below._

_See [helm install](https://helm.sh/docs/helm/helm_install/) for command documentation._

### Uninstall Chart

```console
helm uninstall [RELEASE_NAME]
```

This removes all the Kubernetes components associated with the chart and deletes the release.

_See [helm uninstall](https://helm.sh/docs/helm/helm_uninstall/) for command documentation._

### Upgrading Chart

```console
helm upgrade [RELEASE_NAME] oci://ghcr.io/prometheus-community/charts/prometheus-node-exporter --install
```

_See [helm upgrade](https://helm.sh/docs/helm/helm_upgrade/) for command documentation._

#### 5.x to 6.x

The default filesystem collector arguments moved from `extraArgs` to the new `defaultArgs` value, and `extraArgs` is now empty, so arguments you add no longer replace the defaults.

If you copied the defaults into your own `extraArgs`, remove them there. node-exporter refuses a flag given twice and would not start.
To change or drop a default, override `defaultArgs` instead.

#### 4.x to 5.x

Version 5.0.0 adds restrictive security context defaults. Host access is unchanged (`hostNetwork`, `hostPID` and the `/proc`, `/sys` and `/` hostPath mounts keep their previous defaults).

- `containerSecurityContext` sets `allowPrivilegeEscalation: false`, `capabilities.drop: [ALL]` and `seccompProfile.type: RuntimeDefault`. These defaults are also applied to `sidecars`.
- `kubeRBACProxy.containerSecurityContext` sets the same three fields.
- The opt-in `permissionInitContainer` (runs as root to fix host file permissions) is unchanged.

Helm merges your values into these defaults. If you set `privileged: true` or add `CAP_SYS_ADMIN` in `containerSecurityContext` (for example for the `perf` collector), also set `allowPrivilegeEscalation: true`, because the API server rejects `allowPrivilegeEscalation: false` together with either of them. To restore the previous behaviour, set the new keys to `null`.

#### 3.x to 4.x

Starting from version 4.0.0, the `node exporter` chart is using the [Kubernetes recommended labels](https://kubernetes.io/docs/concepts/overview/working-with-objects/common-labels/). Therefore you have to delete the daemonset before you upgrade.

```console
kubectl delete daemonset -l app=prometheus-node-exporter
helm upgrade -i prometheus-node-exporter prometheus-community/prometheus-node-exporter
```

If you use your own custom [ServiceMonitor](https://github.com/prometheus-operator/prometheus-operator/blob/main/Documentation/api-reference/api.md#servicemonitor) or [PodMonitor](https://github.com/prometheus-operator/prometheus-operator/blob/main/Documentation/api-reference/api.md#podmonitor), please ensure to upgrade their `selector` fields accordingly to the new labels.

#### From 2.x to 3.x

Change the following:

```yaml
hostRootFsMount: true
```

to:

```yaml
hostRootFsMount:
  enabled: true
  mountPropagation: HostToContainer
```

## Configuring

See [Customizing the Chart Before Installing](https://helm.sh/docs/intro/using_helm/#customizing-the-chart-before-installing). To see all configurable options with detailed comments, visit the chart's [values.yaml](./values.yaml), or run these configuration commands:

```console
helm show values oci://ghcr.io/prometheus-community/charts/prometheus-node-exporter
```

### kube-rbac-proxy

You can enable `prometheus-node-exporter` endpoint protection using `kube-rbac-proxy`. By setting `kubeRBACProxy.enabled: true`, this chart will deploy a RBAC proxy container protecting the node-exporter endpoint.
To authorize access, authenticate your requests (via a `ServiceAccount` for example) with a `ClusterRole` attached such as:

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: prometheus-node-exporter-read
rules:
  - apiGroups: [ "" ]
    resources: ["services/node-exporter-prometheus-node-exporter"]
    verbs:
      - get
```

See [kube-rbac-proxy examples](https://github.com/brancz/kube-rbac-proxy/tree/master/examples/resource-attributes) for more details.

## Troubleshooting

### `path "/" is mounted on "/" but it is not a shared or slave mount`

The root filesystem mount (`hostRootFsMount`) uses `mountPropagation: HostToContainer` by default, which needs `/` on the node to be a shared or slave mount. Some single-node setups, for example k3s or kind inside WSL2 or Docker Desktop, mount `/` as private, and the container then fails to start with:

```text
Error: failed to generate container "..." spec: failed to generate spec: path "/" is mounted on "/" but it is not a shared or slave mount
```

Turn off mount propagation for the root filesystem mount:

```yaml
hostRootFsMount:
  enabled: true
  mountPropagation: ""
```

The root filesystem is still mounted and its metrics are still collected; filesystems mounted on the node after the pod starts only appear after the pod restarts. When the chart is installed as part of kube-prometheus-stack, set the same values under `prometheus-node-exporter:`.
