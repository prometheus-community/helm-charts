{{/* vim: set filetype=mustache: */}}
{{/* Expand the name of the chart. This is suffixed with -alertmanager, which means subtract 13 from longest 63 available */}}
{{- define "kube-prometheus-stack.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 50 | trimSuffix "-" -}}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
The components in this chart create additional resources that expand the longest created name strings.
The longest name that gets created adds and extra 37 characters, so truncation should be 63-35=26.
*/}}
{{- define "kube-prometheus-stack.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 26 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 26 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 26 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/* Fullname suffixed with -operator */}}
{{/* Adding 9 to 26 truncation of kube-prometheus-stack.fullname */}}
{{- define "kube-prometheus-stack.operator.fullname" -}}
{{- if .Values.prometheusOperator.fullnameOverride -}}
{{- .Values.prometheusOperator.fullnameOverride | trunc 35 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-operator" (include "kube-prometheus-stack.fullname" .) -}}
{{- end }}
{{- end }}

{{/* Prometheus custom resource instance name */}}
{{- define "kube-prometheus-stack.prometheus.crname" -}}
{{- if .Values.cleanPrometheusOperatorObjectNames }}
{{- include "kube-prometheus-stack.fullname" . }}
{{- else }}
{{- print (include "kube-prometheus-stack.fullname" .) "-prometheus" }}
{{- end }}
{{- end }}

{{/* Alertmanager custom resource instance name */}}
{{- define "kube-prometheus-stack.alertmanager.crname" -}}
{{- if .Values.cleanPrometheusOperatorObjectNames }}
{{- include "kube-prometheus-stack.fullname" . }}
{{- else }}
{{- print (include "kube-prometheus-stack.fullname" .) "-alertmanager" -}}
{{- end }}
{{- end }}

{{/* ThanosRuler custom resource instance name */}}
{{/* Subtracting 1 from 26 truncation of kube-prometheus-stack.fullname */}}
{{- define "kube-prometheus-stack.thanosRuler.crname" -}}
{{- if .Values.cleanPrometheusOperatorObjectNames }}
{{- include "kube-prometheus-stack.fullname" . }}
{{- else }}
{{- print (include "kube-prometheus-stack.fullname" . | trunc 25 | trimSuffix "-") "-thanos-ruler" -}}
{{- end }}
{{- end }}

{{/* Shortened name suffixed with thanos-ruler */}}
{{- define "kube-prometheus-stack.thanosRuler.name" -}}
{{- default (printf "%s-thanos-ruler" (include "kube-prometheus-stack.name" .)) .Values.thanosRuler.name -}}
{{- end }}

{{/* Create chart name and version as used by the chart label. */}}
{{- define "kube-prometheus-stack.chartref" -}}
{{- replace "+" "_" .Chart.Version | printf "%s-%s" .Chart.Name -}}
{{- end }}

{{/* Generate basic labels */}}
{{- define "kube-prometheus-stack.labels" }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: "{{ replace "+" "_" .Chart.Version }}"
app.kubernetes.io/part-of: {{ template "kube-prometheus-stack.name" . }}
chart: {{ template "kube-prometheus-stack.chartref" . }}
release: {{ $.Release.Name | quote }}
heritage: {{ $.Release.Service | quote }}
{{- if .Values.commonLabels}}
{{ toYaml .Values.commonLabels }}
{{- end }}
{{- end }}

{{/* Create the name of kube-prometheus-stack service account to use */}}
{{- define "kube-prometheus-stack.operator.serviceAccountName" -}}
{{- if .Values.prometheusOperator.serviceAccount.create -}}
    {{ default (include "kube-prometheus-stack.operator.fullname" .) .Values.prometheusOperator.serviceAccount.name }}
{{- else -}}
    {{ default "default" .Values.prometheusOperator.serviceAccount.name }}
{{- end -}}
{{- end -}}

{{/* Create the name of kube-prometheus-stack service account to use */}}
{{- define "kube-prometheus-stack.operator.admissionWebhooks.serviceAccountName" -}}
{{- if .Values.prometheusOperator.serviceAccount.create -}}
    {{ default (printf "%s-webhook" (include "kube-prometheus-stack.operator.fullname" .)) .Values.prometheusOperator.admissionWebhooks.deployment.serviceAccount.name }}
{{- else -}}
    {{ default "default" .Values.prometheusOperator.admissionWebhooks.deployment.serviceAccount.name }}
{{- end -}}
{{- end -}}

{{/* Create the name of prometheus service account to use */}}
{{- define "kube-prometheus-stack.prometheus.serviceAccountName" -}}
{{- if .Values.prometheus.serviceAccount.create -}}
    {{ default (print (include "kube-prometheus-stack.fullname" .) "-prometheus") .Values.prometheus.serviceAccount.name }}
{{- else -}}
    {{ default "default" .Values.prometheus.serviceAccount.name }}
{{- end -}}
{{- end -}}

{{/*
Name of the Secret holding the Prometheus service account token that the control-plane
ServiceMonitors authenticate with by default. The chart only creates that Secret alongside the
service account, so fail with an actionable message rather than render a ServiceMonitor pointing at
a Secret that will never exist. Only reached when a component still carries the default
`authorization`, so overriding or clearing it keeps working with prometheus disabled.
*/}}
{{- define "kube-prometheus-stack.prometheus.tokenSecretName" -}}
{{- if not (and .Values.prometheus.enabled .Values.prometheus.serviceAccount.create .Values.prometheus.serviceAccount.createTokenSecret) -}}
{{- fail "The control-plane ServiceMonitors authenticate by default with the Secret created by prometheus.serviceAccount.createTokenSecret, which is only rendered when prometheus.enabled and prometheus.serviceAccount.create are also true. Enable them, or set the serviceMonitor.authorization of each enabled control-plane component to a Secret you manage yourself, or to null to scrape without authentication." -}}
{{- end -}}
{{ include "kube-prometheus-stack.prometheus.serviceAccountName" . }}-token
{{- end -}}

{{/* Create the name of alertmanager service account to use */}}
{{- define "kube-prometheus-stack.alertmanager.serviceAccountName" -}}
{{- if .Values.alertmanager.serviceAccount.create -}}
    {{ default (print (include "kube-prometheus-stack.fullname" .) "-alertmanager") .Values.alertmanager.serviceAccount.name }}
{{- else -}}
    {{ default "default" .Values.alertmanager.serviceAccount.name }}
{{- end -}}

{{- end -}}

{{/* Create the name of thanosRuler service account to use */}}
{{- define "kube-prometheus-stack.thanosRuler.serviceAccountName" -}}
{{- if .Values.thanosRuler.serviceAccount.create -}}
    {{ default (include "kube-prometheus-stack.thanosRuler.name" .) .Values.thanosRuler.serviceAccount.name }}
{{- else -}}
    {{ default "default" .Values.thanosRuler.serviceAccount.name }}
{{- end -}}
{{- end -}}

{{/*
Allow the release namespace to be overridden for multi-namespace deployments in combined charts
*/}}
{{- define "kube-prometheus-stack.namespace" -}}
  {{- if .Values.namespaceOverride -}}
    {{- .Values.namespaceOverride -}}
  {{- else -}}
    {{- .Release.Namespace -}}
  {{- end -}}
{{- end -}}

{{/*
Use the grafana namespace override for multi-namespace deployments in combined charts
*/}}
{{- define "kube-prometheus-stack-grafana.namespace" -}}
  {{- if .Values.grafana.namespaceOverride -}}
    {{- .Values.grafana.namespaceOverride -}}
  {{- else -}}
    {{- .Release.Namespace -}}
  {{- end -}}
{{- end -}}

{{/*
Use the Alertmanager namespace override for multi-namespace deployments in combined charts
*/}}
{{- define "kube-prometheus-stack-alertmanager.namespace" -}}
  {{- if .Values.alertmanager.namespaceOverride -}}
    {{- .Values.alertmanager.namespaceOverride -}}
  {{- else -}}
    {{- include "kube-prometheus-stack.namespace" . -}}
  {{- end -}}
{{- end -}}

{{/*
Allow kubelet job name to be overridden
*/}}
{{- define "kube-prometheus-stack-kubelet.name" -}}
  {{- if index .Values "kubelet" "jobNameOverride" -}}
    {{- index .Values "kubelet" "jobNameOverride" -}}
  {{- else -}}
    {{- print "kubelet" -}}
  {{- end -}}
{{- end -}}


{{/*
Allow kube-controller-manager job name to be overridden
*/}}
{{- define "kube-prometheus-stack-kube-controller-manager.name" -}}
  {{- if index .Values "kubeControllerManager" "jobNameOverride" -}}
    {{- index .Values "kubeControllerManager" "jobNameOverride" -}}
  {{- else -}}
    {{- print "kube-controller-manager" -}}
  {{- end -}}
{{- end -}}


{{/*
Allow kube-scheduler job name to be overridden
*/}}
{{- define "kube-prometheus-stack-kube-scheduler.name" -}}
  {{- if index .Values "kubeScheduler" "jobNameOverride" -}}
    {{- index .Values "kubeScheduler" "jobNameOverride" -}}
  {{- else -}}
    {{- print "kube-scheduler" -}}
  {{- end -}}
{{- end -}}


{{/*
Allow kube-proxy job name to be overridden
*/}}
{{- define "kube-prometheus-stack-kube-proxy.name" -}}
  {{- if index .Values "kubeProxy" "jobNameOverride" -}}
    {{- index .Values "kubeProxy" "jobNameOverride" -}}
  {{- else -}}
    {{- print "kube-proxy" -}}
  {{- end -}}
{{- end -}}

{{/*
Allow kube-apiserver job name to be overridden
*/}}
{{- define "kube-prometheus-stack-kube-apiserver.name" -}}
  {{- if index .Values "kubeApiServer" "jobNameOverride" -}}
    {{- index .Values "kubeApiServer" "jobNameOverride" -}}
  {{- else -}}
    {{- print "apiserver" -}}
  {{- end -}}
{{- end -}}

{{/*
Allow kube-state-metrics job name to be overridden
*/}}
{{- define "kube-prometheus-stack-kube-state-metrics.name" -}}
  {{- if index .Values "kube-state-metrics" "nameOverride" -}}
    {{- index .Values "kube-state-metrics" "nameOverride" -}}
  {{- else -}}
    {{- print "kube-state-metrics" -}}
  {{- end -}}
{{- end -}}

{{/*
Use the kube-state-metrics namespace override for multi-namespace deployments in combined charts
*/}}
{{- define "kube-prometheus-stack-kube-state-metrics.namespace" -}}
  {{- if index .Values "kube-state-metrics" "namespaceOverride" -}}
    {{- index .Values "kube-state-metrics" "namespaceOverride" -}}
  {{- else -}}
    {{- .Release.Namespace -}}
  {{- end -}}
{{- end -}}

{{/*
Use the prometheus-node-exporter namespace override for multi-namespace deployments in combined charts
*/}}
{{- define "kube-prometheus-stack-prometheus-node-exporter.namespace" -}}
  {{- if index .Values "prometheus-node-exporter" "namespaceOverride" -}}
    {{- index .Values "prometheus-node-exporter" "namespaceOverride" -}}
  {{- else -}}
    {{- .Release.Namespace -}}
  {{- end -}}
{{- end -}}

{{/* Allow KubeVersion to be overridden. */}}
{{- define "kube-prometheus-stack.kubeVersion" -}}
  {{- default .Capabilities.KubeVersion.Version .Values.kubeVersionOverride -}}
{{- end -}}

{{/* Get value based on current Kubernetes version */}}
{{- define "kube-prometheus-stack.kubeVersionDefaultValue" -}}
  {{- $values := index . 0 -}}
  {{- $kubeVersion := index . 1 -}}
  {{- $old := index . 2 -}}
  {{- $new := index . 3 -}}
  {{- $default := index . 4 -}}
  {{- if kindIs "invalid" $default -}}
    {{- if semverCompare $kubeVersion (include "kube-prometheus-stack.kubeVersion" $values) -}}
      {{- print $new -}}
    {{- else -}}
      {{- print $old -}}
    {{- end -}}
  {{- else -}}
    {{- print $default }}
  {{- end -}}
{{- end -}}

{{/* Get value for kube-controller-manager depending on insecure scraping availability */}}
{{- define "kube-prometheus-stack.kubeControllerManager.insecureScrape" -}}
  {{- $values := index . 0 -}}
  {{- $insecure := index . 1 -}}
  {{- $secure := index . 2 -}}
  {{- $userValue := index . 3 -}}
  {{- include "kube-prometheus-stack.kubeVersionDefaultValue" (list $values ">= 1.22-0" $insecure $secure $userValue) -}}
{{- end -}}

{{/* Get value for kube-scheduler depending on insecure scraping availability */}}
{{- define "kube-prometheus-stack.kubeScheduler.insecureScrape" -}}
  {{- $values := index . 0 -}}
  {{- $insecure := index . 1 -}}
  {{- $secure := index . 2 -}}
  {{- $userValue := index . 3 -}}
  {{- include "kube-prometheus-stack.kubeVersionDefaultValue" (list $values ">= 1.23-0" $insecure $secure $userValue) -}}
{{- end -}}

{{/* Sets default scrape limits for servicemonitor */}}
{{- define "servicemonitor.scrapeLimits" -}}
{{- with .sampleLimit }}
sampleLimit: {{ . }}
{{- end }}
{{- with .targetLimit }}
targetLimit: {{ . }}
{{- end }}
{{- with .labelLimit }}
labelLimit: {{ . }}
{{- end }}
{{- with .labelNameLengthLimit }}
labelNameLengthLimit: {{ . }}
{{- end }}
{{- with .labelValueLengthLimit }}
labelValueLengthLimit: {{ . }}
{{- end }}
{{- if kindIs "bool" .extraScrapeMetrics }}
extraScrapeMetrics: {{ .extraScrapeMetrics }}
{{- end }}
{{- end -}}

{{/*
To help compatibility with other charts which use global.imagePullSecrets.
Allow either an array of {name: pullSecret} maps (k8s-style), or an array of strings (more common helm-style).
global:
  imagePullSecrets:
  - name: pullSecret1
  - name: pullSecret2

or

global:
  imagePullSecrets:
  - pullSecret1
  - pullSecret2
*/}}
{{- define "kube-prometheus-stack.imagePullSecrets" -}}
{{- range .Values.global.imagePullSecrets }}
  {{- if eq (typeOf .) "map[string]interface {}" }}
- {{ toYaml . | trim }}
  {{- else }}
- name: {{ . }}
  {{- end }}
{{- end }}
{{- end -}}

{{- define "kube-prometheus-stack.operator.admission-webhook.dnsNames" }}
{{- $fullname := include "kube-prometheus-stack.operator.fullname" . }}
{{- $namespace := include "kube-prometheus-stack.namespace" . }}
{{- $fullname }}
{{ $fullname }}.{{ $namespace }}.svc
{{- if .Values.prometheusOperator.admissionWebhooks.deployment.enabled }}
{{ $fullname }}-webhook
{{ $fullname }}-webhook.{{ $namespace }}.svc
{{- end }}
{{- end }}

{{/* To help configure the kubelet servicemonitor for http or https. */}}
{{- define "kube-prometheus-stack.kubelet.scheme" }}
{{- if .Values.kubelet.serviceMonitor.https }}https{{ else }}http{{ end }}
{{- end }}
{{- define "kube-prometheus-stack.kubelet.authConfig" }}
{{- if .Values.kubelet.serviceMonitor.https }}
{{- with .Values.kubelet.serviceMonitor.tlsConfig }}
tlsConfig:
  {{- tpl (toYaml .) $ | nindent 2 }}
{{- end }}
{{- with include "kube-prometheus-stack.controlPlane.authorization" (dict "serviceMonitor" .Values.kubelet.serviceMonitor "root" .) }}
{{ . }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Name of the variant of prometheus.controlPlaneScrapeClass without authorization, for components scraped over http.
*/}}
{{- define "kube-prometheus-stack.controlPlane.httpScrapeClassName" -}}
{{ .Values.prometheus.controlPlaneScrapeClass.name }}-http
{{- end -}}

{{/*
Scrape class of a control-plane ServiceMonitor: its own serviceMonitor.scrapeClass, otherwise
prometheus.controlPlaneScrapeClass when that is enabled. Takes a dict with "serviceMonitor" and "root".
Set "http" to true when the component is scraped over http, to select the variant without authorization.
*/}}
{{- define "kube-prometheus-stack.controlPlane.scrapeClass" -}}
{{- $controlPlaneScrapeClass := .root.Values.prometheus.controlPlaneScrapeClass -}}
{{- if .serviceMonitor.scrapeClass -}}
{{ .serviceMonitor.scrapeClass }}
{{- else if and .root.Values.prometheus.enabled $controlPlaneScrapeClass.enabled -}}
{{- if .http -}}
{{ include "kube-prometheus-stack.controlPlane.httpScrapeClassName" .root }}
{{- else -}}
{{ $controlPlaneScrapeClass.name }}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Authorization of a control-plane ServiceMonitor endpoint. Left out when the ServiceMonitor uses
prometheus.controlPlaneScrapeClass, as an endpoint's own authorization takes precedence over its scrape class.
Takes a dict with "serviceMonitor" and "root". Set "http" to true when the component is scraped over http: the
default token Secret is then left out, so that the token is not sent in clear text. Other credentials are kept.
*/}}
{{- define "kube-prometheus-stack.controlPlane.authorization" -}}
{{- $controlPlaneScrapeClass := .root.Values.prometheus.controlPlaneScrapeClass -}}
{{- if not (and .root.Values.prometheus.enabled $controlPlaneScrapeClass.enabled (eq (include "kube-prometheus-stack.controlPlane.scrapeClass" .) $controlPlaneScrapeClass.name)) -}}
{{- with .serviceMonitor.authorization -}}
{{- if not (and $.http (contains "kube-prometheus-stack.prometheus.tokenSecretName" (toYaml .))) -}}
authorization:
  {{- tpl (toYaml .) $.root | nindent 2 }}
{{- end -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/* "true" when the node-local agent scrapes the control plane (prometheus.controlPlaneAgent) */}}
{{- define "kube-prometheus-stack.controlPlaneAgent.enabled" -}}
{{- if and .Values.prometheus.enabled .Values.prometheus.controlPlaneAgent.enabled -}}
{{- if .Values.prometheus.agentMode -}}
{{- fail "prometheus.controlPlaneAgent cannot be combined with prometheus.agentMode" -}}
{{- end -}}
true
{{- end -}}
{{- end -}}

{{/*
"true" when the node-local agent scrapes this component, in place of its Service and ServiceMonitor.
A component with explicit endpoints runs outside of the cluster and stays on its ServiceMonitor.
Takes a dict with "component" (the values of e.g. kubeEtcd) and "root".
*/}}
{{- define "kube-prometheus-stack.controlPlaneAgent.scrapes" -}}
{{- if and (include "kube-prometheus-stack.controlPlaneAgent.enabled" .root) .root.Values.kubernetesServiceMonitors.enabled .component.enabled .component.serviceMonitor.enabled (not .component.endpoints) -}}
true
{{- end -}}
{{- end -}}

{{- define "kube-prometheus-stack.controlPlaneAgent.fullname" -}}
{{ include "kube-prometheus-stack.fullname" . }}-control-plane
{{- end -}}

{{/* Labels without "release", which the podMonitorSelector of Prometheus matches by default */}}
{{- define "kube-prometheus-stack.controlPlaneAgent.labels" -}}
app: {{ include "kube-prometheus-stack.name" . }}-control-plane-agent
app.kubernetes.io/component: control-plane-agent
{{- toYaml (omit (include "kube-prometheus-stack.labels" . | fromYaml) "release") | nindent 0 }}
{{- end -}}

{{/* Operator feature gates. The control-plane agent needs PrometheusAgentDaemonSet. */}}
{{- define "kube-prometheus-stack.operator.featureGates" -}}
{{- $gates := deepCopy (.Values.prometheusOperator.featureGates | default dict) -}}
{{- if include "kube-prometheus-stack.controlPlaneAgent.enabled" . -}}
{{- $_ := set $gates "PrometheusAgentDaemonSet" true -}}
{{- end -}}
{{- toYaml $gates -}}
{{- end -}}

{{/* To help configure anti-affinity rules for Prometheus pods */}}
{{- define "kube-prometheus-stack.prometheus.pod-anti-affinity.matchExpressions" }}
{{- if .Values.prometheus.agentMode }}
- {key: app.kubernetes.io/name, operator: In, values: [prometheus-agent]}
- {key: app.kubernetes.io/instance, operator: In, values: [{{ template "kube-prometheus-stack.prometheus.crname" . }}]}
{{- else }}
- {key: app.kubernetes.io/name, operator: In, values: [prometheus]}
- {key: app.kubernetes.io/instance, operator: In, values: [{{ template "kube-prometheus-stack.prometheus.crname" . }}]}
{{- end }}
{{- end }}

{{/* To help configure Grafana operator folder settings (folder, folderUID, or folderRef) */}}
{{- define "kube-prometheus-stack.grafana.operator.folder" }}
{{- $folder := .Values.grafana.operator.folder }}
{{- $folderUID := .Values.grafana.operator.folderUID }}
{{- $folderRef := .Values.grafana.operator.folderRef }}
{{- if not (or
  (and $folder (not $folderUID) (not $folderRef))
  (and (not $folder) $folderUID (not $folderRef))
  (and (not $folder) (not $folderUID) $folderRef)
)}}
{{- fail "grafana.operator: only one of folder, folderUID, or folderRef must be set" }}
{{- end }}
{{- if $folder }}
folder: {{ $folder | quote }}
{{- else if $folderUID }}
folderUID: {{ $folderUID | quote }}
{{- else if $folderRef }}
folderRef: {{ $folderRef | quote }}
{{- end }}
{{- end }}

{{/*
Render a full Gateway API route object.
Shared by the route and routePerReplica templates.
Expects a dict:
  { "context": $, "route": <route values>, "name": <string>, "namespace": <string>,
    "labelApp": <string>, "hostnames": <list>, "serviceName": <string>, "servicePort": <string|int> }
*/}}
{{- define "kube-prometheus-stack.route" -}}
{{- $context := .context -}}
{{- $route := .route -}}
apiVersion: {{ $route.apiVersion | default "gateway.networking.k8s.io/v1" }}
kind: {{ $route.kind | default "HTTPRoute" }}
metadata:
  {{- with $route.annotations }}
  annotations:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  name: {{ .name }}
  namespace: {{ .namespace }}
  labels:
    app: {{ .labelApp }}
    {{- include "kube-prometheus-stack.labels" $context | nindent 4 }}
    {{- with $route.labels }}
    {{- toYaml . | nindent 4 }}
    {{- end }}
spec:
  {{- with $route.parentRefs }}
  parentRefs:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  {{- with .hostnames }}
  hostnames:
    {{- tpl (toYaml .) $context | nindent 4 }}
  {{- end }}
  rules:
    {{- include "kube-prometheus-stack.route.rules" (dict "context" $context "route" $route "serviceName" .serviceName "servicePort" .servicePort) | trim | nindent 4 }}
{{- end }}

{{/*
Render the rules block for a Gateway API route.
Shared by the route and routePerReplica templates.
Expects a dict: { "context": $, "route": <route values>, "serviceName": <string>, "servicePort": <string|int> }
*/}}
{{- define "kube-prometheus-stack.route.rules" -}}
{{- $context := .context -}}
{{- $route := .route -}}
{{- if $route.additionalRules }}
{{- tpl (toYaml $route.additionalRules) $context }}
{{- end }}
{{- if $route.httpsRedirect }}
- filters:
    - type: RequestRedirect
      requestRedirect:
        scheme: https
        statusCode: 301
{{- else }}
- backendRefs:
    - group: ""
      kind: Service
      weight: 1
      name: {{ .serviceName }}
      port: {{ .servicePort }}
  {{- with $route.filters }}
  filters:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  {{- with $route.matches }}
  matches:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  {{- if eq ($route.kind | default "HTTPRoute") "HTTPRoute" }}
  {{- with $route.timeouts }}
  timeouts:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  {{- end }}
  {{- with $route.sessionPersistence }}
  sessionPersistence:
    {{- toYaml . | nindent 4 }}
  {{- end }}
{{- end }}
{{- end }}
