# Kopia Docker Stack

A proof-of-concept Docker stack for Kopia.
This setup includes a custom patch adding support for secrets files, as well as Rclone for extended storage backends.
Note: This configuration is intended for testing and experimentation only. It is not production-ready.

## 🎯 Features

- **Kopia 0.22.3** with custom patch for secrets file support
- **Rclone 1.72.1** built-in for compatibility with many storage backends
- **HTTPS Web Interface** (port 51515)
- **GRPC API** for integration and automation
- **Secure secrets management** via Docker secrets and files
- **Multi-architecture support** (AMD64, ARM64)
- **Flexible configuration** via environment variables
- **Sophisticated entrypoint** for user/group management and FUSE mounting

## 📋 Requirements

- Docker and Docker Compose
- Linux (or Docker compatible)
- Required environment variables:
  ```bash
  TZ              # Timezone (e.g., Europe/Paris)
  PUID            # User ID (e.g., 1000)
  PGID            # Group ID (e.g., 1000)
  APP_USER        # Username (e.g., kopia)
  APP_GROUP       # Group name (e.g., kopia)
  ```

## 🚀 Installation and Launch

### 1. Clone the repository
```bash
mkdir -p /opt/docker/stacks
cd /opt/docker/stacks
git clone https://github.com/AlexpFr/kopia-stack.git
cd kopia-stack
```

### 2. Configure environment variables
Create a `.env` file:
```bash
TZ=Europe/Paris
PUID=1000
PGID=1000
APP_USER=kopia
APP_GROUP=kopia
APPDATA_PATH=/opt/docker/data
SECRETS_PATH=/opt/docker/secrets
```

### 3. Create secrets files
```bash
SECRETS_PATH=/opt/docker/secrets
mkdir -p "${SECRETS_PATH}"
chmod 700 "${SECRETS_PATH}"
set +o history
echo "your-repo-password" > "${SECRETS_PATH}/kopia-server-cfg-repo-password.secret"
echo "your-api-password" > "${SECRETS_PATH}/kopia-server-cfg-api-password.secret"
echo "your-ui-password" > "${SECRETS_PATH}/kopia-server-cfg-ui-password.secret"
echo "your-control-password" > "${SECRETS_PATH}/kopia-server-cli-api-password.secret"
set -o history
chmod 600 "${SECRETS_PATH}"/*.secret
```

### 4. Build and start
```bash
docker build --progress=plain -t kopia-patch:0.22.3-1 -f Dockerfile build/.
docker compose up -d
```

### 5. Access the interface
Open your browser and navigate to:
```
https://<your-ip>:51515
```

## ⚙️ Configuration

### Main environment variables

**Logging & Time**
```yaml
KOPIA_LOG_LEVEL: "info"            # [debug, info, warning, error]
KOPIA_CONSOLE_TIMESTAMPS: "true"   # Display timestamps in logs
TZ: "Europe/Paris"                 # Timezone
```

**Server**
```yaml
KOPIA_SERVER_START: "true"                          # Start server
KOPIA_SERVER_CFG__BIND_ADDRESS: "0.0.0.0:51515"    # Bind address
KOPIA_SERVER_CFG__API_ENABLE: "true"               # Enable API
KOPIA_SERVER_CFG__UI_ENABLE: "true"                # Enable Web interface
KOPIA_SERVER_CFG__GRPC_ENABLE: "true"              # Enable GRPC
```

**Authentication**
```yaml
KOPIA_SERVER_CFG__REPO_PASSWORD_FILE: '/run/secrets/kopia-server-cfg-repo-password.secret'
KOPIA_SERVER_CFG__API_PASSWORD_FILE: '/run/secrets/kopia-server-cfg-api-password.secret'
KOPIA_SERVER_CFG__UI_PASSWORD_FILE: '/run/secrets/kopia-server-cfg-ui-password.secret'
KOPIA_SERVER_CLI__API_PASSWORD_FILE: '/run/secrets/kopia-server-cli-api-password.secret'
```

**TLS/SSL**
```yaml
KOPIA_SERVER_CFG__TLS_GENERATE_CERT: "true"        # Generate self-signed certificate
KOPIA_SERVER_CFG__TLS_CERT_FILE: /run/secrets/fullchain.pem
KOPIA_SERVER_CFG__TLS_KEY_FILE: /run/secrets/privkey.pem
```

For more configuration details, see the `compose.yml` file or the official Kopia documentation.

## 📦 Architecture

### Components

- **Dockerfile**: Multi-stage image building Kopia from source with custom patch
- **compose.yml**: Docker Compose orchestration with complete configuration
- **build/entrypoint.sh**: Intelligent initialization script (user/group management, secrets, FUSE)
- **build/kopia-secrets-files-support.patch**: Patch for secrets file support

## 🔐 Security

- **Privileged container** for FUSE mounting support
- **Environment variables** for user/group management
- **Docker Secrets support** for passwords
- **Auto-generated TLS** or custom certificates
- **Minimal required Linux capabilities** for operation

## 📖 Additional Documentation

- [Kopia - Official Documentation](https://kopia.io/docs/)
- [Rclone - Supported Backends](https://rclone.org/overview/)
- [Kopia Server Start Options](doc/commandServerStart-ARGS.md)

## 🛠️ Troubleshooting

**Server fails to start**
```bash
docker logs kopia-server
```

**Insufficient permissions**
Make sure PUID/PGID match your user and FUSE is available on the host.

**Self-signed certificate**
The image automatically generates a self-signed certificate. Accept the browser warning or provide your own certificates via secrets.

