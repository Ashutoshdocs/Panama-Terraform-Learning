#!/bin/bash
set -e

echo "Updating packages..."
sudo apt-get update -y

echo "Installing nginx..."
sudo apt-get install nginx -y

echo "Copying Website..."
sudo cp /home/azureuser/index.html /var/www/html/index.html

sudo systemctl enable nginx
sudo systemctl restart nginx

echo "Provisioner Completed Successfully"
