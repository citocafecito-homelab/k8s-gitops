{{- with secret "secret/data/ntfy" -}}
server {
    listen 80;
    server_name _;

    location / {
        proxy_set_header Authorization "Bearer {{ .Data.data.ADMIN_TOKEN }}";
        proxy_pass http://ntfy-server.core.svc.cluster.local:80;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        
        # Soporte WebSockets
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
    }
}
{{- end -}}