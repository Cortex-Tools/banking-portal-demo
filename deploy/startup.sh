#!/bin/bash
# GCE startup script: runs the latest banking-portal-demo image on port 80 and
# re-pulls it from Artifact Registry every 5 minutes (simple continuous deployment, no inbound access needed).
set -e
IMAGE=europe-west9-docker.pkg.dev/prod-9qqhpm/banking-portal/banking-portal-demo:latest
if ! command -v docker >/dev/null; then
  apt-get update -y && apt-get install -y docker.io
  systemctl enable --now docker
fi
cat >/usr/local/bin/bpd-deploy.sh <<EOS
#!/bin/bash
# Artifact Registry auth with the VM service account (metadata server token)
TOKEN=\$(curl -s -H "Metadata-Flavor: Google" http://metadata.google.internal/computeMetadata/v1/instance/service-accounts/default/token | sed -E 's/.*"access_token":"([^"]+)".*/\1/')
echo "\$TOKEN" | docker login -u oauth2accesstoken --password-stdin https://europe-west9-docker.pkg.dev >/dev/null 2>&1
docker pull $IMAGE >/dev/null 2>&1 || exit 0
RUNNING=\$(docker inspect -f '{{.Image}}' bpd 2>/dev/null || true)
LATEST=\$(docker image inspect -f '{{.Id}}' $IMAGE)
if [ "\$RUNNING" != "\$LATEST" ]; then
  docker rm -f bpd >/dev/null 2>&1 || true
  docker run -d --name bpd --restart unless-stopped -p 80:8080 $IMAGE
fi
EOS
chmod +x /usr/local/bin/bpd-deploy.sh
cat >/etc/systemd/system/bpd-deploy.service <<EOS
[Unit]
Description=Deploy banking-portal-demo
[Service]
Type=oneshot
ExecStart=/usr/local/bin/bpd-deploy.sh
EOS
cat >/etc/systemd/system/bpd-deploy.timer <<EOS
[Unit]
Description=Re-pull banking-portal-demo every 5 minutes
[Timer]
OnBootSec=30s
OnUnitActiveSec=5min
[Install]
WantedBy=timers.target
EOS
systemctl daemon-reload
systemctl enable --now bpd-deploy.timer
/usr/local/bin/bpd-deploy.sh
