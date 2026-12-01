{{- with secret "secret/data/ntfy" -}}
listen-http: ":80"
base-url: "https://ntfy.citocafecito.work"

database-url: "postgresql://{{ .Data.data.DATABASE_USERNAME }}:{{ .Data.data.DATABASE_PASSWORD }}@ntfy-postgresql:5432/{{ .Data.data.DATABASE_NAME }}"

attachment-cache-dir: "s3://{{ .Data.data.S3_USER }}:{{ .Data.data.S3_PASSWORD }}@ntfy?region=garage&endpoint=http://garage.storage.svc.cluster.local:3900&disable_http2=true"
attachment-file-size-limit: "15M"
attachment-expiry-duration: "3h"

web-root: "disable"

auth-default-access: "deny-all"
auth-users:
- "{{ .Data.data.ADMIN_USER }}:{{ .Data.data.ADMIN_PASSWORD }}:admin"

auth-tokens:
- "{{ .Data.data.ADMIN_USER }}:{{ .Data.data.ADMIN_TOKEN }}"
{{- end -}}