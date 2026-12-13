{{- define "wiki.fullname" -}}
{{ .Release.Name }}
{{- end }}

{{- define "wiki.selectorLabels" -}}
app.kubernetes.io/name: wiki
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "wiki.dbHost" -}}
{{- if .Values.postgresql.enabled -}}
{{ .Release.Name }}-postgresql
{{- else -}}
{{ required "externalDatabase.host est obligatoire" .Values.externalDatabase.host }}
{{- end -}}
{{- end }}
