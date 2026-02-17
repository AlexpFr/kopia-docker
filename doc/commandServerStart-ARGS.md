commandServerStart.setup() [file:133]
    │
    ├─→ Flags propres (30 flags)
    │
    ├─→ c.sf.setup(svc, cmd) [file:135]
    │   └─→ serverFlags (3 flags)
    │
    └─→ c.co.setup(svc, cmd) [file:134]
        ├─→ connectOptions (10 flags)
        │
        └─→ c.cacheSizeFlags.setup(cmd) [file:136]
            └─→ cacheSizeFlags (8 flags)


| Flag                             | Type     | Default        | EnVar                         | Hidden | Description                                                       |
| -------------------------------- | -------- | -------------- | ----------------------------- | ------ | ----------------------------------------------------------------- |
| --html                           | path     | ""             |                               |        | Server the provided HTML at the root URL                          |
| --ui                             | bool     | true           |                               |        | Start the server with HTML UI                                     |
| --grpc                           | bool     | true           |                               |        | Start the GRPC server                                             |
| --control-api                    | bool     | true           |                               |        | Start the control API                                             |
| --refresh-interval               | duration | 4h             |                               |        | Frequency for refreshing repository status                        |
| --insecure                       | bool     | false          |                               | ✓      | Allow insecure configurations (do not use in production)          |
| --max-concurrency                | int      | 0              |                               |        | Maximum number of server goroutines                               |
| --without-password               | bool     | false          |                               | ✓      | Start the server without a password                               |
| --random-password                | bool     | false          |                               | ✓      | Generate random password and print to stderr                      |
| --htpasswd-file                  | file     | ""             |                               | ✓      | Path to htpasswd file that contains allowed user@hostname entries |
| --random-server-control-password | bool     | false          |                               | ✓      | Generate random server control password and print to stderr       |
| --server-control-username        | string   | server-control | KOPIA_SERVER_CONTROL_USER     |        | Server control username                                           |
| --server-control-password        | string   | ""             | KOPIA_SERVER_CONTROL_PASSWORD |        | Server control password                                           |
| --auth-cookie-signing-key        | string   | ""             | KOPIA_AUTH_COOKIE_SIGNING_KEY | ✓      | Force particular auth cookie signing key                          |
| --log-scheduler                  | bool     | true           |                               | ✓      | Enable logging of scheduler actions                               |
| --min-maintenance-interval       | duration | 60s            |                               | ✓      | Minimum maintenance interval                                      |
| --shutdown-on-stdin              | bool     | false          |                               | ✓      | Shut down the server when stdin handle has closed                 |
| --tls-generate-cert              | bool     | false          |                               | ✓      | Generate TLS certificate                                          |
| --tls-cert-file                  | string   | ""             |                               |        | TLS certificate PEM                                               |
| --tls-key-file                   | string   | ""             |                               |        | TLS key PEM file                                                  |
| --tls-generate-rsa-key-size      | int      | 4096           |                               | ✓      | TLS RSA Key size (bits)                                           |
| --tls-generate-cert-valid-days   | int      | 3650           |                               | ✓      | How long should the TLS certificate be valid                      |
| --tls-generate-cert-name         | []string | ["127.0.0.1"]  |                               | ✓      | Host names/IP addresses to generate TLS certificate for           |
| --tls-print-server-cert          | bool     | false          |                               | ✓      | Print server certificate                                          |
| --async-repo-connect             | bool     | false          |                               | ✓      | Connect to repository asynchronously                              |
| --persistent-logs                | bool     | true           |                               |        | Persist logs in a file                                            |
| --ui-title-prefix                | string   | ""             | KOPIA_UI_TITLE_PREFIX         | ✓      | UI title prefix                                                   |
| --ui-preferences-file            | string   | ""             |                               |        | Path to JSON file storing UI preferences                          |
| --log-server-requests            | bool     | false          |                               | ✓      | Log server requests                                               |
| --disable-csrf-token-checks      | bool     | false          |                               | ✓      | Disable CSRF token                                                |
| --shutdown-grace-period          | duration | 5s             |                               |        | Grace period for shutting down the server                         |
| --kopiaui-notifications          | bool     | false          |                               |        | Enable notifications to be printed to stdout for KopiaUI          |



| Flag              | Type   | Default                | EnVar                 | Hidden | Description                       |
| ----------------- | ------ | ---------------------- | --------------------- | ------ | --------------------------------- |
| --address         | string | http://127.0.0.1:51515 |                       |        | Server address                    |
| --server-username | string | kopia                  | KOPIA_SERVER_USERNAME |        | HTTP server username (basic auth) |
| --server-password | string | ""                     | KOPIA_SERVER_PASSWORD |        | HTTP server password (basic auth) |


| Flag                               | Type     | Default | EnVar                   | Hidden | Description                                           |
| ---------------------------------- | -------- | ------- | ----------------------- | ------ | ----------------------------------------------------- |
| --cache-directory                  | path     | ""      | KOPIA_CACHE_DIRECTORY   |        | Cache directory                                       |
| --override-hostname                | string   | ""      |                         | ✓      | Override hostname used by this repository connection  |
| --override-username                | string   | ""      |                         | ✓      | Override username used by this repository connection  |
| --check-for-updates                | bool     | true    | KOPIA_CHECK_FOR_UPDATES |        | Periodically check for Kopia updates on GitHub        |
| --readonly                         | bool     | false   |                         |        | Make repository read-only to avoid accidental changes |
| --permissive-cache-loading         | bool     | false   |                         | ✓      | Do not fail when loading bad cache index entries      |
| --description                      | string   | ""      |                         |        | Human-readable description of the repository          |
| --enable-actions                   | bool     | false   |                         |        | Allow snapshot actions                                |
| --repository-format-cache-duration | duration | 0       |                         | ✓      | Duration of kopia.repository format blob cache        |
| --disable-repository-format-cache  | bool     | false   |                         | ✓      | Disable caching of kopia.repository format blob       |


| Flag                           | Type     | Default (code) | Description                                                  |
| ------------------------------ | -------- | -------------- | ------------------------------------------------------------ |
| --content-cache-size-mb        | int64    | 5000           | Desired size of local content cache (soft limit)             |
| --content-cache-size-limit-mb  | int64    | 0              | Maximum size of local content cache (hard limit)             |
| --content-min-sweep-age        | duration | 0              | Minimal age of content cache item to be subject to sweeping  |
| --metadata-cache-size-mb       | int64    | 5000           | Desired size of local metadata cache (soft limit)            |
| --metadata-cache-size-limit-mb | int64    | 0              | Maximum size of local metadata cache (hard limit)            |
| --metadata-min-sweep-age       | duration | 0              | Minimal age of metadata cache item to be subject to sweeping |
| --index-min-sweep-age          | duration | 0              | Minimal age of index cache item to be subject to sweeping    |
| --max-list-cache-duration      | duration | 30s            | Duration of index cache                                      |