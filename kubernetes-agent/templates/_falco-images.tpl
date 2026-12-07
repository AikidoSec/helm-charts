{{/* The bundled Falco chart only supports tags. Override its image helpers to accept digests. */}}
{{- define "falco.image" -}}
{{- include "kubernetes-agent.falcoImageReference" (dict "image" .Values.image "defaultTag" .Chart.AppVersion) -}}
{{- end -}}

{{- define "falco.driverLoader.image" -}}
{{- include "kubernetes-agent.falcoImageReference" (dict "image" .Values.driver.loader.initContainer.image "defaultTag" .Chart.AppVersion) -}}
{{- end -}}

{{- define "kubernetes-agent.falcoImageReference" -}}
{{- with .image.registry -}}
{{- printf "%s/" . -}}
{{- end -}}
{{- if .image.digest -}}
{{- printf "%s@%s" .image.repository .image.digest -}}
{{- else -}}
{{- printf "%s:%s" .image.repository (default .defaultTag .image.tag) -}}
{{- end -}}
{{- end -}}

{{/* Report the configured Falco version even when the image is referenced by digest. */}}
{{- define "falco.labels" -}}
helm.sh/chart: {{ include "falco.chart" . }}
{{ include "falco.selectorLabels" . }}
{{- $version := .Chart.AppVersion }}
{{- if .Values.image.digest }}
{{- $version = default $version .Values.image.tag }}
{{- end }}
{{- with $version }}
app.kubernetes.io/version: {{ . | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}
