#!/bin/bash -e

CERTFILE=/etc/ssl/self-signed/$DOMAIN/cert.pem
KEYFILE=/etc/ssl/self-signed/$DOMAIN/key.pem

main() {
    [ -f "$CERTFILE" ] || generate_ssl_cert
    generate_nginx_ssl_proxy_conf > /etc/nginx/conf.d/default.conf
}

generate_ssl_cert() {
    mkdir -p $(dirname "$CERTFILE")
    openssl req -subj "/CN=$DOMAIN" -x509 -newkey rsa:4096 -nodes -keyout "$KEYFILE" -out "$CERTFILE" -days 365

}

generate_nginx_ssl_proxy_conf() {
    local websockets_enabled="${WEBSOCKETS:-true}"
    cat <<EOF
map \$http_upgrade \$connection_upgrade {
    default upgrade;
    ''      close;
}

server {
    listen       443 ssl default;
    server_name  "$DOMAIN";

    ssl_certificate $CERTFILE;
    ssl_certificate_key $KEYFILE;

    location / {
        proxy_pass http://$BACKEND;
        proxy_pass_request_headers on;
        proxy_set_header Host \$host;
EOF
    if [ "$websockets_enabled" = "true" ] || [ "$websockets_enabled" = "1" ] || [ "$websockets_enabled" = "yes" ]; then
        cat <<EOF2
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection \$connection_upgrade;
EOF2
    fi
    cat <<EOF3
    }
}
EOF3
}

main
