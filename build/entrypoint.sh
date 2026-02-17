#!/usr/bin/env bash
set -euo pipefail
trap 'echo "❌ Error at line ${LINENO}: command \`${BASH_COMMAND}\` (exit code \$?)" >&2' ERR

# ============================================================================
# Kopia Docker Entrypoint
# ============================================================================

readonly SCRIPT_VERSION="2.2"

# ============================================================================
# Banner & Info
# ============================================================================

print_banner() {
  echo "========================================"
  echo "      Kopia Docker Entrypoint v${SCRIPT_VERSION}      "
  echo "========================================"
  [[ -f "/banner-asciiart.txt" ]] && cat /banner-asciiart.txt && echo ""
  echo ""
  echo "Versions:"
  printf "  Debian: %s\n" "$(cat /etc/debian_version 2>/dev/null || echo 'unknown')"
  printf "  Kopia:  %s\n" "$(kopia --version 2>/dev/null | head -n1 | awk '{print $1}' || echo 'unknown')"
  printf "  Rclone: %s\n" "$(rclone --version 2>/dev/null | head -n1 | awk '{print $2}' || echo 'unknown')"
  echo ""
}

# ============================================================================
# User/Group Management
# ============================================================================

setup_user_and_group() {
  local puid="${PUID:-1000}"
  local pgid="${PGID:-1000}"
  local app_user="${APP_USER:-kopia}"
  local app_group="${APP_GROUP:-kopia}"

  # Create group if needed
  if ! getent group "${pgid}" >/dev/null 2>&1; then
    groupadd -g "${pgid}" "${app_group}" || \
    echo "❌ Could not create group: ${app_group} (${pgid})" >&2
  fi

  # Create user if needed
  if ! id -u "${puid}" >/dev/null 2>&1; then
    useradd -u "${puid}" -g "${pgid}" -M -s /usr/sbin/nologin "${app_user}" || \
    echo "❌ Could not create user: ${app_user} (${puid})" >&2
  fi

  echo "User:  $(id -nu "${puid}") (${puid})"
  echo "Group: $(getent group "${pgid}" | cut -d: -f1) (${pgid})"
  echo ""
}

# ============================================================================
# Build Kopia Server Command
# ============================================================================

# Global variable for arguments
declare -a KOPIA_ARGS=()

add_arg() {
  local env_var="$1"
  local flag="$2"
  local value="${!env_var:-}"
  
  if [[ -n "${value}" ]]; then
    KOPIA_ARGS+=( "${flag}=${value}" )
  fi
}

add_bool_arg() {
  local env_var="$1"
  local flag="$2"
  local value="${!env_var:-}"
  
  if [[ -n "${value}" ]]; then
    case "${value,,}" in
      true|1|yes|on)
        KOPIA_ARGS+=( "${flag}" )
        ;;
      false|0|no|off)
        KOPIA_ARGS+=( "--no-${flag#--}" )
        ;;
      *)
        echo "⚠️  Invalid boolean value for ${flag}: '${value}'" >&2
        ;;
    esac
  fi
}

build_kopia_server_command() {
  KOPIA_ARGS=()  # Reset before each call

  add_arg "KOPIA_LOG_LEVEL"                          "--log-level"
  add_arg "KOPIA_SERVER_CFG__REPO_PASSWORD"          "--password"
  add_arg "KOPIA_SERVER_CFG__REPO_DESCRIPTION"       "--description"
  add_arg "KOPIA_SERVER_CFG__BIND_ADDRESS"           "--address"

  add_arg "KOPIA_SERVER_CFG__TLS_CERT_FILE"          "--tls-cert-file"
  add_arg "KOPIA_SERVER_CFG__TLS_KEY_FILE"           "--tls-key-file"

  add_arg "KOPIA_SERVER_CFG__API_USERNAME"           "--server-control-username"
  add_arg "KOPIA_SERVER_CFG__API_PASSWORD"           "--server-control-password"

  add_arg "KOPIA_SERVER_CFG__UI_USERNAME"            "--server-username"
  add_arg "KOPIA_SERVER_CFG__UI_PASSWORD"            "--server-password"

  add_arg "KOPIA_SERVER_CFG__REPO_PASSWORD_FILE_ARG" "--server-cfg-repo-password-file"
  add_arg "KOPIA_SERVER_CFG__API_PASSWORD_FILE_ARG"  "--server-cfg-api-password-file"
  add_arg "KOPIA_SERVER_CFG__UI_PASSWORD_FILE_ARG"   "--server-cfg-ui-password-file"

  add_bool_arg "KOPIA_SERVER_CFG__API_ENABLE"        "--control-api"
  add_bool_arg "KOPIA_SERVER_CFG__UI_ENABLE"         "--ui"
  add_bool_arg "KOPIA_SERVER_CFG__GRPC_ENABLE"       "--grpc"

  # Add extra args provided via KOPIA_SERVER_EXTRA_ARGS
  if [[ -n "${KOPIA_SERVER_EXTRA_ARGS:-}" ]]; then
    while IFS= read -r line; do
      [[ -z "$line" || "${line:0:1}" == "#" ]] && continue
      for arg in $line; do
        KOPIA_ARGS+=( "$arg" )
      done
    done <<< "${KOPIA_SERVER_EXTRA_ARGS}"
  fi

  printf '%s\n' "${KOPIA_ARGS[@]}"
}

print_environment_vars() {
  echo "Environment Variables:"
  env | sort | grep '^KOPIA_' || echo "  (none)"
  echo ""
}

maybe_generate_tls_cert() {
  [[ "${KOPIA_SERVER_CFG__TLS_GENERATE_CERT}" == "true" ]] || return 0

  # If no cert/key present, start kopia with --tls-generate-cert,
  # wait for generation, then stop.
  local have_cert="true"
  [[ -f "${KOPIA_SERVER_CFG__TLS_CERT_FILE:-}" ]] || have_cert="false"
  [[ -f "${KOPIA_SERVER_CFG__TLS_KEY_FILE:-}" ]] || have_cert="false"

  if [[ "${have_cert}" == "true" ]]; then
    return 0
  fi

  echo "⚠️  Missing TLS certificates, starting server with --tls-generate-cert"
  echo "───────────────────────────"

  # Prepare certs directory
  install -d -o "${PUID:-0}" -g "${PGID:-0}" -m 700 "${KOPIA_SSL_CERTS_DIR}" || \
  echo "❌  Could not create TLS certs directory: ${KOPIA_SSL_CERTS_DIR}" >&2

  # Common args + cert generation
  mapfile -t kopia_args < <(build_kopia_server_command)

  echo ""
  print_environment_vars
  echo "Command: kopia server start --no-ui --no-grpc --tls-generate-cert"
  printf "  %s\n" "${kopia_args[@]}"
  echo ""
  echo "🚀 Starting Kopia server and generate certificate..."

  gosu "${PUID:-1000}:${PGID:-1000}" kopia server start --no-ui --no-grpc --tls-generate-cert "${kopia_args[@]}" &
  local kopia_pid=$!

  sleep 1
  local tries=0
  local stop_loop=0
  trap 'stop_loop=1; kill "${kopia_pid}" 2>/dev/null || true; wait "${kopia_pid}" 2>/dev/null || true; exit 130' SIGINT SIGTERM

  set +o pipefail
  while ! kopia server status 2>&1 | grep -q -F "certificate"; do
    ((tries++)) || true
    if (( tries > 15 )); then
      echo "❌ TLS certificate generation timeout."
      kill "${kopia_pid}" 2>/dev/null || true
      wait "${kopia_pid}" 2>/dev/null || true
      exit 1
    fi
    echo "🔄 TLS certificate not ready yet, waiting...(${tries})"
    # Sleep total 1s, but check stop_loop every 0.1s
    for _ in {1..10}; do
      [[ $stop_loop -eq 1 ]] && break 2
      sleep 0.1
    done
  done
  set -o pipefail
  trap - SIGINT SIGTERM

  [[ "${KOPIA_SERVER_CFG__TLS_CERT_TO_TTRUSTED:-}" == "false" ]] || addSelsSignedCertToTrusted
  
  echo "✅ Certificates generated, stopping temporary server..."
  kill "${kopia_pid}" 2>/dev/null || true
  wait "${kopia_pid}" 2>/dev/null || true
}

extract_and_export_cert_fingerprint() {
  [[ "${KOPIA_SERVER_CLI__TLS_ENV_FINGERPRINT:-}" == "false"  ]] && return 0
  local cert_file="${KOPIA_SERVER_CFG__TLS_CERT_FILE:-}"
  local bash_env="${BASH_ENV:-}"
  install -d -o "${PUID:-0}" -g "${PGID:-0}" -m 700 "${bash_env%/*}" || true
  
  [[ -n "${cert_file}" && -f "${cert_file}" ]] || return 0
  
  # Extract new fingerprint
  local fp
  fp="$(openssl x509 -in "${cert_file}" -noout -fingerprint -sha256 2>/dev/null | sed 's/://g' | cut -f2 -d= || true)"
  
  [[ -n "${fp}" ]] || {
    echo "❌  Could not extract certificate fingerprint, please check your TLS certificate."
    exit 1
  }
  
  # Retrieve old fingerprint
  local old_fp=""
  [[ -f "${bash_env}" ]] && \
    old_fp="$(grep KOPIA_SERVER_CERT_FINGERPRINT "${bash_env}" 2>/dev/null | cut -d= -f2 | tr -d "'")" || \
    echo "Aucun ancien fingerprint trouvé dans le BASH_ENV : ${bash_env}"
  
  # Rewrite only if necessary
  if [[ ! -f "${bash_env}" ]] || [[ "${fp}" != "${old_fp}" ]]; then
    install -d -o "${PUID:-0}" -g "${PGID:-0}" -m 700 "${bash_env%/*}"
    printf '%s\n' \
      "export KOPIA_SERVER_CERT_FINGERPRINT='${fp}'" | \
      install -D -o "${PUID:-0}" -g "${PGID:-0}" -m 600 /dev/stdin "${bash_env}"
  fi

  echo "🔑  Certificate fingerprint: ${fp}"
}

addSelsSignedCertToTrusted() {
  local cert_file="${KOPIA_SERVER_CFG__TLS_CERT_FILE:-}"
  
  [[ -n "${cert_file}" && -f "${cert_file}" ]] || return 0
  
  # Add certificate to system trust store
  cp "${cert_file}" /usr/local/share/ca-certificates/kopia-server.crt
  update-ca-certificates --fresh >/dev/null 2>&1 || true
  echo "✅ Added Kopia server TLS certificate to system trusted certificates."
}

# ============================================================================
# Main Entrypoint Logic
# ============================================================================

main() {
  if [[ "${KOPIA_SERVER_START:-false}" == "true" ]]; then
    print_banner
    setup_user_and_group
    maybe_generate_tls_cert
    extract_and_export_cert_fingerprint

    mapfile -t kopia_args < <(build_kopia_server_command)

    echo ""
    print_environment_vars
    echo "Command: kopia server start"
    printf "  %s\n" "${kopia_args[@]}"
    echo ""
    echo "🚀 Starting Kopia server..."

    # Execute as non-root user with gosu
    exec gosu "${PUID:-1000}:${PGID:-1000}" kopia server start "${kopia_args[@]}"
  else
    # Passthrough mode
    exec "$@"
  fi
}

# ============================================================================
# Entry Point
# ============================================================================

main "$@"
