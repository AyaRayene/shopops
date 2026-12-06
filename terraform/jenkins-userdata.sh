#!/bin/bash
# Installation automatique de Jenkins + outils CI/CD (Amazon Linux 2023)
set -x

# Swap de 2 Go : la machine t3.small n'a que 2 Go de RAM, utile pour les builds Docker
dd if=/dev/zero of=/swapfile bs=1M count=3072
chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile && echo "/swapfile none swap sw 0 0" >> /etc/fstab

# Java, Docker, Git
dnf install -y java-21-amazon-corretto-headless docker git
systemctl enable --now docker

# kubectl
curl -sLo /usr/local/bin/kubectl "https://dl.k8s.io/release/$(curl -sL https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
chmod +x /usr/local/bin/kubectl

# Trivy (scanner de vulnérabilités)
curl -sfL https://raw.githubusercontent.com/aquasecurity/trivy/main/contrib/install.sh | sh -s -- -b /usr/local/bin

# Jenkins (fichier .war lancé par systemd)
useradd -m -d /var/lib/jenkins jenkins
usermod -aG docker jenkins
curl -sLo /opt/jenkins.war https://get.jenkins.io/war-stable/latest/jenkins.war

cat > /etc/systemd/system/jenkins.service <<'UNIT'
[Unit]
Description=Jenkins
After=network.target docker.service

[Service]
User=jenkins
Environment=JENKINS_HOME=/var/lib/jenkins
ExecStart=/usr/lib/jvm/java-21-amazon-corretto/bin/java -Xmx900m -jar /opt/jenkins.war --httpPort=8080
Restart=always

[Install]
WantedBy=multi-user.target
UNIT

systemctl daemon-reload
systemctl enable --now jenkins
echo "INSTALLATION TERMINEE" > /tmp/install-done
