# ==========================
#  Kernel Ascent Test Image
# ==========================
FROM alpine:latest
LABEL image-title="Kernel Ascent - Vulnerable Demo Image"
LABEL maintainer="Yasir Mehmood"
LABEL purpose="Privilege Escalation Detection Demo"
LABEL version="v2-vuln-demo"

# Install useful packages and build tools (we compile one small helper)
RUN set -eux; apk update; apk add --no-cache \
	bash zsh sudo shadow coreutils findutils grep util-linux nano \
	iputils procps file less vim curl wget tar zip unzip net-tools \
	openssh openssl ca-certificates busybox-extras \
	libcap libc6-compat gcc musl-dev make pkgconfig; \
	rm -rf /var/cache/apk/*

WORKDIR /app
COPY ./recon.sh .

# Create groups/users safely (shells installed above)
RUN set -eux; \
    if ! getent group devops >/dev/null 2>&1; then addgroup devops; fi; \
    if ! getent passwd pentester >/dev/null 2>&1; then useradd -m -s /bin/bash pentester; fi; \
    if ! getent passwd devops >/dev/null 2>&1; then useradd -m -s /bin/zsh -g devops devops; fi; \
    echo "pentester:toor" | chpasswd; \
    echo "devops:devops123" | chpasswd; \
    echo "pentester ALL=(ALL) NOPASSWD:grep" > /etc/sudoers.d/pentester; \
    echo "devops ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/devops; \
    chmod 0440 /etc/sudoers.d/pentester /etc/sudoers.d/devops; \
    chown pentester:pentester ./recon.sh;

# Create a bunch of "interesting" files, directories and misconfigurations
RUN set -eux; \
    mkdir -p /opt/secrets /opt/insecure /opt/tools /tmp/test /var/backups /var/www/html /srv/data /home/pentester/testspace /home/devops/testspace; \
    printf "PRIVATE_KEY=super_secret_key_123\n" > /opt/secrets/config.key; \
    printf "API_TOKEN=hidden_token_value\n" > /opt/secrets/api_token.bak; \
    printf "aws_access_key_id = AKIAFAKEKEY\naws_secret_access_key = fake_secret\n" > /root/.aws_credentials_backup; \
    mkdir -p /home/pentester/.aws; printf "[default]\naws_access_key_id = AKIA_PENTEST\naws_secret_access_key = PENTEST_SECRET\n" > /home/pentester/.aws/credentials; \
    printf "Server configuration backup\n" > /etc/httpd.conf; \
    printf "Database dump placeholder\n" > /srv/data/users.sql; \
    printf "Old config backup\n" > /var/backups/config.conf.bak; \
    printf "Debug log for internal testing\n" > /var/log/debug.log; \
    mkdir -p /home/pentester/testspace; \
    printf "User Credentials Found:\nJimmy:cr7theg0at\n" > /home/pentester/testspace/passwords.txt; \
    mkdir -p /home/pentester/.ssh; printf "ssh-pub-key" > /home/pentester/.ssh/authorized_keys; \
    mkdir -p /home/devops/.ssh; printf "devops-private" > /home/devops/.ssh/id_rsa; \
    printf '#!/bin/sh\necho "insecure-runner $*"\n' > /opt/insecure/ls; chmod +x /opt/insecure/ls; \
    printf '#!/bin/bash\necho "hello tmp script"\n' > /tmp/test/temp.sh; chmod +x /tmp/test/temp.sh; \
    printf 'backup' > /srv/data/config.conf.bak; zip -j /srv/data/config.zip /srv/data/config.conf.bak >/dev/null 2>&1 || true; \
    printf "<html><body>Insecure web root</body></html>" > /var/www/html/index.html; \
    printf 'export PATH=/opt/insecure:$PATH' > /etc/profile.d/insecure_path.sh; chmod 644 /etc/profile.d/insecure_path.sh

# Now assign ownerships that are "suspicious"
RUN set -eux; \
    chown pentester:pentester /opt/secrets/config.key || true; \
    chown pentester:devops /etc/httpd.conf || true; \
    chown devops:devops /var/log/debug.log || true; \
    chown pentester:pentester /home/pentester/testspace/passwords.txt || true; \
    chown devops:devops /home/devops/.ssh/id_rsa || true; \
    chown pentester:pentester /home/pentester/.aws/credentials || true; \
    chown pentester:pentester /tmp/test/temp.sh || true; \
    chown -R pentester:pentester /home/pentester || true

# Set insecure permissions intentionally (for detection)
RUN set -eux; \
    chmod 666 /opt/secrets/api_token.bak || true; \
    chmod 640 /opt/secrets/config.key || true; \
    chmod 777 /tmp/test || true; \
    chmod 777 /tmp/test/temp.sh || true; \
    chmod 666 /var/log/debug.log || true; \
    chmod 777 /var/www/html || true; \
    chmod 644 /etc/profile.d/insecure_path.sh || true

# Create a writable cron file owned by non-root (dangerous misconfiguration)
RUN set -eux; mkdir -p /etc/cron.d; \
    printf '#!/bin/sh\n# run backup\n' > /etc/cron.d/pentest_hourly; \
    printf '*/30 * * * * pentester /tmp/test/temp.sh\n' >> /etc/cron.d/pentest_hourly; \
    chmod 0644 /etc/cron.d/pentest_hourly; \
    chown pentester:pentester /etc/cron.d/pentest_hourly || true

# Try to set SUID on /bin/ping and /usr/bin/nano if present
RUN set -eux; if [ -x /bin/ping /usr/bin/nano /usr/bin/su ]; then chmod u+s /bin/ping /usr/bin/nano /usr/bin/su || true; fi

# Make /opt/insecure world-writable to emulate PATH hijack possibility
RUN set -eux; chmod 777 /opt/insecure || true

# Expose nothing special; just demo container
ENV TEST_MODE=VULN_DEMO
ENV TOOLKIT_PATH=/opt/tools
ENV PENTEST_USER=pentester
ENV DEVOPS_USER=devops
ENV PATH="/app:${PATH}"

# Ensure script is executable
RUN chmod +x /app/recon.sh || true

# Start as pentester by default (demonstrates non-root findings)
USER pentester
WORKDIR /app
CMD ["/bin/bash"]
