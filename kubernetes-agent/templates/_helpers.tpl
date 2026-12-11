{{/*
Expand the name of the chart.
*/}}
{{- define "kubernetes-agent.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "kubernetes-agent.fullname" -}}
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
{{- define "kubernetes-agent.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "kubernetes-agent.imageReference" -}}
{{- if .digest -}}
{{- printf "%s@%s" .repository .digest -}}
{{- else -}}
{{- printf "%s:%v" .repository (required "image.tag is required when image.digest is empty" .tag) -}}
{{- end -}}
{{- end -}}

{{/*
Common labels
*/}}
{{- define "kubernetes-agent.labels" -}}
helm.sh/chart: {{ include "kubernetes-agent.chart" . }}
{{ include "kubernetes-agent.selectorLabels" . }}
app.kubernetes.io/version: {{ .Values.agent.image.tag | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "kubernetes-agent.selectorLabels" -}}
app.kubernetes.io/name: {{ include "kubernetes-agent.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use for the agent
*/}}
{{- define "kubernetes-agent.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "kubernetes-agent.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Create the name of the service account to use for the sbom collector
*/}}
{{- define "sbom-collector.serviceAccountName" -}}
{{- if .Values.sbomCollector.serviceAccount.create }}
{{- default (include "sbom-collector.name" .) .Values.sbomCollector.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.sbomCollector.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Calculate GOMEMLIMIT value based on memory limit
Set Go memory limit to 90% of container memory limit (min 100 MiB)
1. Convert memory limit to MiB (Gi -> MiB * 1024, Mi -> MiB * 1)
2. Calculate 90% with 100 MiB minimum
3. Use GiB if result >= 1024 MiB, otherwise use MiB
*/}}
{{- define "kubernetes-agent.goMemLimit" -}}
{{- $memMiB := 0 -}}
{{- if contains "Gi" .Values.agent.resources.limits.memory -}}
  {{- $memMiB = mul (.Values.agent.resources.limits.memory | replace "Gi" "" | int) 1024 -}}
{{- else -}}
  {{- $memMiB = (.Values.agent.resources.limits.memory | replace "Mi" "" | int) -}}
{{- end -}}
{{- $goMemLimit := max 100 (mul (div $memMiB 10) 9) -}}
{{- $goMemLimit }}MiB
{{- end -}}

{{- define "kubernetes-sbom-collector.goMemLimit" -}}
{{- $memMiB := 0 -}}
{{- if contains "Gi" .Values.sbomCollector.resources.limits.memory -}}
  {{- $memMiB = mul (.Values.sbomCollector.resources.limits.memory | replace "Gi" "" | int) 1024 -}}
{{- else -}}
  {{- $memMiB = (.Values.sbomCollector.resources.limits.memory | replace "Mi" "" | int) -}}
{{- end -}}
{{- $goMemLimit := max 100 (mul (div $memMiB 10) 9) -}}
{{- $goMemLimit }}MiB
{{- end -}}

{{/*
Get the secret name to use for the agent configuration.
Uses externalSecret if provided, otherwise uses the chart name.
*/}}
{{- define "kubernetes-agent.secretName" -}}
{{- if .Values.agent.externalSecret -}}
{{- .Values.agent.externalSecret -}}
{{- else -}}
{{- include "kubernetes-agent.fullname" . -}}
{{- end -}}
{{- end -}}

{{/*
Calculate startup probe failure threshold based on controllerCacheSyncTimeout
Parse timeout value (e.g., "30m", "1h", "300s") and convert to failure threshold
with 10-second period checks.
*/}}
{{- define "kubernetes-agent.startupProbeFailureThreshold" -}}
{{- $timeout := .Values.agent.controllerCacheSyncTimeout -}}
{{- $seconds := 0 -}}
{{- if hasSuffix "s" $timeout -}}
  {{- $seconds = ($timeout | replace "s" "" | int) -}}
{{- else if hasSuffix "m" $timeout -}}
  {{- $seconds = mul ($timeout | replace "m" "" | int) 60 -}}
{{- else if hasSuffix "h" $timeout -}}
  {{- $seconds = mul ($timeout | replace "h" "" | int) 3600 -}}
{{- else -}}
  {{- $seconds = 300 -}}
{{- end -}}
{{- $failureThreshold := div $seconds 10 -}}
{{- max 30 $failureThreshold -}}
{{- end -}}

{{- define "sbom-collector.name" -}}
{{- printf "%s-sbom-collector" (include "kubernetes-agent.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
SBOM Collector selector labels
*/}}
{{- define "sbom-collector.selectorLabels" -}}
app.kubernetes.io/name: {{ include "sbom-collector.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: sbom-collector
{{- end }}

{{/*
SBOM Collector labels
*/}}
{{- define "sbom-collector.labels" -}}
helm.sh/chart: {{ include "kubernetes-agent.chart" . }}
{{ include "sbom-collector.selectorLabels" . }}
{{- if .Values.sbomCollector.image.tag }}
app.kubernetes.io/version: {{ .Values.sbomCollector.image.tag | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/* Preserve the socket defaults when --reuse-values uses an older chart's values. An explicit empty list disables the corresponding entries. */}}
{{- define "sbom-collector.runtimeSocketVolumes" -}}
{{- if eq (int .Values.sbomCollector.securityContext.runAsUser) 0 -}}
{{- if hasKey .Values.sbomCollector "runtimeSockets" -}}
{{- with .Values.sbomCollector.runtimeSockets -}}
{{- toYaml . -}}
{{- end -}}
{{- else -}}
- name: docker-sock
  hostPath:
    path: /var/run/docker.sock
- name: containerd-sock
  hostPath:
    path: /run/containerd/containerd.sock
{{- end -}}
{{- end -}}
{{- end }}

{{- define "sbom-collector.runtimeSocketMounts" -}}
{{- if eq (int .Values.sbomCollector.securityContext.runAsUser) 0 -}}
{{- if hasKey .Values.sbomCollector "runtimeSocketMounts" -}}
{{- with .Values.sbomCollector.runtimeSocketMounts -}}
{{- toYaml . -}}
{{- end -}}
{{- else -}}
- name: docker-sock
  mountPath: /var/run/docker.sock
  readOnly: true
- name: containerd-sock
  mountPath: /run/containerd/containerd.sock
  readOnly: true
{{- end -}}
{{- end -}}
{{- end }}

{{/*
Name of the Falco DaemonSet. Used for the agent's RBAC rule and passed to the agent as
FALCO_DAEMONSET_NAME.
Must match the Falco subchart's DaemonSet name, which is derived from falco.nameOverride.
Mirrors Falco's own fullname logic rather than reusing kubernetes-agent.fullname, because
the Falco subchart does not see the parent chart's fullnameOverride.
*/}}
{{- define "kubernetes-agent.runtimeDetectionName" -}}
{{- if .Values.falco.fullnameOverride -}}
{{- .Values.falco.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default "falco" .Values.falco.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
The URL that Falco uses to deliver detection events to the agent.
Uses runtimeDetection.httpOutputUrl if set, otherwise auto-computes from the agent's service name.
*/}}
{{- define "kubernetes-agent.runtimeDetectionHttpOutputUrl" -}}
{{- if .Values.runtimeDetection.httpOutputUrl -}}
{{- .Values.runtimeDetection.httpOutputUrl -}}
{{- else -}}
{{- printf "http://%s:%d/detection" (include "kubernetes-agent.fullname" .) (.Values.runtimeDetection.port | int) -}}
{{- end -}}
{{- end -}}
