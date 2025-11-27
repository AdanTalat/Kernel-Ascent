# ==========================
#  Kernel Ascent Test Image
# ==========================
FROM alpine:3.19
LABEL image-title="Kernel Ascent - Vulnerable Demo Image"
LABEL maintainer="Yasir Mehmood"
LABEL purpose="Privilege Escalation Detection Demo"
LABEL version="v3-vuln-demo"

WORKDIR /app
COPY ./recon.sh .

# Install useful packages and build tools.
RUN set -eux; apk update; apk add --no-cache \
	bash sudo shadow coreutils findutils grep util-linux nano gcc \
	iputils procps file less vim curl wget tar zip unzip net-tools \
	openssh openssl ca-certificates busybox-extras libcap tmux make \
	libc6-compat musl-dev pkgconfig gzip enscript ghostscript groff; \
	rm -rf /var/cache/apk/*;

# Creating some groups & users safely with Shells assigned.
RUN set -eux; \
    if ! getent group devops >/dev/null 2>&1; then addgroup devops; fi; \
    if ! getent passwd pentester >/dev/null 2>&1; then useradd -m -s /bin/bash pentester; fi; \
    if ! getent passwd devops >/dev/null 2>&1; then useradd -m -s /bin/zsh -g devops devops; fi; \
    echo "pentester:toor" | chpasswd; \
    echo "devops:devops123" | chpasswd; \
    echo "pentester ALL=(ALL) NOPASSWD: /usr/bin/grep" > /etc/sudoers.d/pentester; \
    echo "devops ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/devops; \
    chmod 0440 /etc/sudoers.d/pentester /etc/sudoers.d/devops;

# Create a bunch of "interesting" files, directories and misconfigurations
RUN set -eux; \
    mkdir -p /opt/secrets /opt/insecure /opt/tools /var/backups /var/www/html /srv/data /home/pentester/testspace /home/devops/machines; \
    printf "PRIVATE_KEY=super_secret_key_123\n" > /opt/secrets/config.key; \
    printf "API_TOKEN=Kernenl_Ascent_is_the_Best\n" > /opt/secrets/api_token.bak; \
    printf "aws_access_key_id = AKIAFAKEKEY\naws_secret_access_key = fake_secret\n" > /root/.aws_credentials_backup; \
    mkdir -p /home/pentester/.aws; \
    printf "[default]\naws_access_key_id = AKIA_PENTEST\naws_secret_access_key = PENTEST_SECRET\n" > /home/pentester/.aws/credentials; \
    printf "Server Configuration backup\nUsername: yasir\nPassword: abc@123" > /etc/httpd.conf; \
    printf "Database dump placeholder\nData Bases List:\n   users\n   visits\n   views\n   products\n   \ntransactions" > /srv/data/users.sql; \
    printf "Old config backup\n" > /var/backups/config.conf.bak; \
    printf "Debug log for internal testing\n" > /var/log/debug.log; \
    printf "User Credentials Found:\nJimmy:cr7theg0at\n" > /home/pentester/testspace/passwords.txt; \
    mkdir -p /home/pentester/.ssh; \
    printf "SSH-Public-Key" > /home/pentester/.ssh/authorized_keys; \
    mkdir -p /home/devops/.ssh; \
    printf "devops-private" > /home/devops/.ssh/id_rsa; \
    printf '#!/bin/sh\necho "insecure-runner $*"\n' > /opt/insecure/ls; chmod +x /opt/insecure/ls; \
    printf 'backup' > /srv/data/config.conf.bak; zip -j /srv/data/config.zip /srv/data/config.conf.bak >/dev/null 2>&1 || true; \
    printf "<html><body>Insecure Web Root</body></html>" > /var/www/html/index.html; \
    printf 'export PATH=/opt/insecure:$PATH' > /etc/profile.d/insecure_path.sh;

# Setting up some necessary ownerships to some important files.
RUN set -eux; \
    chown pentester:pentester /opt/secrets/config.key || true; \
    chown devops:devops /etc/httpd.conf || true; \
    chown devops:devops /var/log/debug.log || true; \
    chown pentester:pentester /home/pentester/testspace/passwords.txt || true; \
    chown devops:devops /home/devops/.ssh/id_rsa || true; \
    chown pentester:pentester /home/pentester/.aws/credentials || true; \
    chown -R pentester:pentester /home/pentester || true;

# Setting up some insecure permissions intentionally for detection.
RUN set -eux; \
    chmod 666 /opt/secrets/api_token.bak || true; \
    chmod 640 /opt/secrets/config.key || true; \
    chmod 666 /var/log/debug.log || true; \
    chmod 777 /var/www/html || true; \
    chmod 644 /etc/profile.d/insecure_path.sh || true

RUN mkdir -p /tmp/test; \
    printf '#!/bin/sh\necho "Temp Backup Script running"\n' > /tmp/test/temp.sh; \
    chmod 777 /tmp/test /tmp/test/temp.sh || true; \
    chown -R pentester:pentester /tmp/test || true;

# Creating a writable Cron-Job file owned by a non-root user.
RUN set -eux; mkdir -p /etc/cron.d; \
    printf '#!/bin/sh\n# run backup\n' > /etc/cron.d/pentest_hourly; \
    printf '*/30 * * * * pentester /tmp/test/temp.sh\n' >> /etc/cron.d/pentest_hourly; \
    chmod 0644 /etc/cron.d/pentest_hourly; \
    chown pentester:pentester /etc/cron.d/pentest_hourly || true;

# Try to set SUID on /bin/ping and /usr/bin/nano if present
RUN set -eux; \
	if [ -x /bin/ping ]; then chmod u+s /bin/ping || true; fi; \
	if [ -x /usr/bin/nano ]; then chmod u+s /usr/bin/nano || true; fi; \
	if [ -x /usr/bin/su ]; then chmod u+s /usr/bin/su || true; fi; \
	if [ -x /usr/bin/curl ]; then chmod u+s /usr/bin/curl || true; fi;

# Making /opt/insecure world-writable to emulate PATH hijack possibility
RUN set -eux; chmod 777 /opt/insecure || true

# Creating some suspicious Environment Varaibles.
ENV TEST_MODE=VULN_DEMO
ENV TOOLKIT_PATH=/opt/tools
ENV PENTEST_USER=pentester
ENV DEVOPS_USER=devops
ENV PATH="/app:${PATH}"

# Installing Sudo 1.9.10 from source
RUN set -eux; apk del sudo || true; \
    apk add --no-cache build-base linux-pam-dev openssl-dev curl tar; \
    SUDO_VERSION=1.9.10; \
    curl -LO https://www.sudo.ws/dist/sudo-${SUDO_VERSION}.tar.gz; \
    tar -xzf sudo-${SUDO_VERSION}.tar.gz; \
    cd sudo-${SUDO_VERSION}; \
    ./configure --prefix=/usr --with-pam --with-env-editor --disable-root-sudo; \
    make -j$(nproc); \
    make install; \
    cd /; rm -rf sudo-${SUDO_VERSION} sudo-${SUDO_VERSION}.tar.gz;

# Ensure script is executable and is owned by Pentester
RUN chmod +x /app/recon.sh || true; \
	chown pentester:pentester ./recon.sh; \
	rm -rf sudo-1.9.10  sudo-1.9.10.tar.gz;

# Start as pentester user by default
USER pentester
WORKDIR /app
CMD ["/bin/bash"]
