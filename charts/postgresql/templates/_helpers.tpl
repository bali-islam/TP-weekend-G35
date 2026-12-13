{{- define "postgresql.fullname" -}}
{{ .Release.Name }}-postgresql
{{- end }}

{{- define "postgresql.selectorLabels" -}}
app.kubernetes.io/name: postgresql
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}
