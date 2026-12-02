{{/*
Expand the name of the chart.
*/}}
{{- define "broker-client.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "broker-client.fullname" -}}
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
Webhook listener port as a decimal integer. Uses atoi because int reads a leading zero as octal.
*/}}
{{- define "broker-client.webhookPort" -}}
{{- .Values.config.webhookListenPort | toString | atoi -}}
{{- end }}

{{/*
Name of the webhook Service. The fullname is truncated first so the suffix keeps it within 63 characters.
*/}}
{{- define "broker-client.webhookServiceName" -}}
{{- printf "%s-webhook" (include "broker-client.fullname" . | trunc 55 | trimSuffix "-") -}}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "broker-client.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "broker-client.labels" -}}
helm.sh/chart: {{ include "broker-client.chart" . }}
{{ include "broker-client.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "broker-client.selectorLabels" -}}
app.kubernetes.io/name: {{ include "broker-client.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "broker-client.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "broker-client.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Image tag
*/}}
{{- define "broker-client.imageTag" -}}
{{- .Values.image.tag | default .Chart.AppVersion }}
{{- end }}

{{/*
CA Bundle secret name
*/}}
{{- define "broker-client.customCaBundleSecretName" -}}
{{- if .Values.config.existingCaBundleSecretName -}}
{{- .Values.config.existingCaBundleSecretName -}}
{{- else -}}
{{ include "broker-client.fullname" . }}-ca-bundle
{{- end -}}
{{- end -}}
