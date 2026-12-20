#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Updating Ubuntu package index..."
apt-get update -y

echo "Installing Docker..."
apt-get install -y docker.io

echo "Enabling and starting Docker..."
systemctl enable docker
systemctl start docker

cd "$SCRIPT_DIR"

echo "Building the Nginx image..."
docker build -t terraform-nginx .

echo "Removing any previous demo container..."
docker rm -f terraform-container 2>/dev/null || true

echo "Starting the Nginx container..."
docker run -d \
  --name terraform-container \
  --restart unless-stopped \
  -p 30080:80 \
  terraform-nginx

echo "Docker deployment completed."
docker ps
