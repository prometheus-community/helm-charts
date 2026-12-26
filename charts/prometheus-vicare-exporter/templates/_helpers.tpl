{{/*
Expand the name of the chart.
*/}}
{{- define "prometheus-vicare-exporter.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "prometheus-vicare-exporter.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "prometheus-vicare-exporter.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "prometheus-vicare-exporter.labels" -}}
helm.sh/chart: {{ include "prometheus-vicare-exporter.chart" . }}
{{ include "prometheus-vicare-exporter.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "prometheus-vicare-exporter.selectorLabels" -}}
app.kubernetes.io/name: {{ include "prometheus-vicare-exporter.name" . | quote }}
app.kubernetes.io/instance: {{ .Release.Name | quote }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "prometheus-vicare-exporter.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "prometheus-vicare-exporter.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Name of the secret with the credentials
*/}}
{{- define "prometheus-vicare-exporter.secretName" -}}
{{- .Values.credentials.existingSecret | default (include "prometheus-vicare-exporter.fullname" .) }}
{{- end }}

{{/*
Renders a map of ID to name as "ID=Name,ID=Name", sorted by ID, for VICARE_DEVICE_NAMES and
VICARE_ROOM_NAMES. The exporter splits entries at commas and at the first "=".
*/}}
{{- define "prometheus-vicare-exporter.nameMapping" -}}
{{- $entries := list }}
{{- range $id, $name := .mapping }}
{{- $name = toString $name }}
{{- if or (contains "," $id) (contains "=" $id) (empty (trim $id)) (contains "," $name) (empty (trim $name)) }}
{{- fail (printf "config.%s: %q: %q is invalid, IDs and names must be set, IDs must not contain \",\" or \"=\" and names must not contain \",\"" $.key $id $name) }}
{{- end }}
{{- $entries = append $entries (printf "%s=%s" $id $name) }}
{{- end }}
{{- join "," $entries }}
{{- end }}
