# Yazi cloud storage quickstart

Browse S3, Google Cloud Storage and Azure Blob containers in Yazi. Read-only (list, preview, copy out). Requires the `opendal-approach` build of Yazi.

## 1. Install

```sh
git clone -b opendal-approach https://github.com/gclarkjr5/yazi.git && cd yazi
rustup update            # Rust 1.99+
cargo build --release    # → ./target/release/yazi
```

Provider CLIs (only the ones you use): `aws` (v2), `gcloud`, `az`. In Nix: `awscli2`, `google-cloud-sdk`, `azure-cli`.

## 2. Config basics

One section per bucket in `~/.config/yazi/vfs.toml`. The section name sets the address:

```toml
[<scheme>.<name>]        # opens as <scheme>://<name>//
kind    = "opendal"
service = "<s3|gcs|azblob>"
# …provider options below; every value must be a quoted string
```

Any other key is passed through to OpenDAL as an option for that service.

## 3. Amazon S3 (SSO profile)

```sh
aws configure sso        # "SSO session name": leave BLANK (Yazi only reads the legacy format)
                         # then: portal URL, SSO region, account, role, profile name
aws sts get-caller-identity --profile <profile>
```

```toml
[s3.<name>]
kind    = "opendal"
service = "s3"
bucket  = "<bucket>"
region  = "<bucket-region>"
profile = "<profile>"
```

- Session expired: `aws sso login --profile <profile>`
- `AWS_*` environment variables override `profile`. Unset them if you connect as the wrong account.
- Access keys via `AWS_ACCESS_KEY_ID`/`AWS_SECRET_ACCESS_KEY` also work. `aws login` and `credential_process` don't.
- S3-compatible storage (MinIO, R2): add `endpoint = "https://…"` (untested).

## 4. Google Cloud Storage (ADC)

```sh
gcloud auth application-default login    # separate from `gcloud auth login`
```

```toml
[gcs.<name>]
kind    = "opendal"
service = "gcs"
bucket  = "<bucket>"
```

- Your account needs **Storage Object Viewer** on the bucket (project owners already have it).
- One ADC file per machine, shared by all tools. Logging in for another account replaces it.
- Service account instead: `credential_path = "/path/to/key.json"`.
- If `XDG_CONFIG_HOME` ≠ `~/.config`: start Yazi with `GOOGLE_APPLICATION_CREDENTIALS=~/.config/gcloud/application_default_credentials.json`.

## 5. Azure Blob (SAS token)

Yazi can't use an `az login` session directly yet: it fails after ~3 min with "failed to load signing credential". Generate a read-only SAS from your login instead:

```sh
az login
# once per storage account: data access (Owner/Contributor alone isn't enough; takes a few minutes to apply)
az role assignment create --role "Storage Blob Data Reader" \
  --assignee-object-id "$(az ad signed-in-user show --query id -o tsv)" --assignee-principal-type User \
  --scope "$(az storage account show -n <account> -g <resource-group> --query id -o tsv)"
# SAS token: read + list, this container, max 7 days
az storage container generate-sas --account-name <account> -n <container> \
  --permissions rl --expiry <YYYY-MM-DD>T00:00Z --https-only --auth-mode login --as-user -o tsv
```

```toml
[azblob.<name>]
kind         = "opendal"
service      = "azblob"
container    = "<container>"
account_name = "<account>"
endpoint     = "https://<account>.blob.core.windows.net"
sas_token    = "<token>"
```

- Regenerate the token when it expires (access errors).
- The token is a secret: keep `vfs.toml` private, and don't put it in a Nix-managed file (`/nix/store` is world-readable).

## 6. Use

| Action | How |
|---|---|
| Open | `yazi '<scheme>://<name>//'` |
| Jump to a bucket | `g` `Space`, type `<scheme>://<name>//` |
| Back / forward | `H` / `L` |
| Preview | `Enter` downloads the file, then it previews |
| Copy to local | `Space` to select, `y`, go to a local folder, `p` |
| Hidden files | `.` |

Shortcut (`~/.config/yazi/keymap.toml`):

```toml
[[mgr.prepend_keymap]]
on  = [ "g", "s" ]
run = "cd 's3://<name>//'"
```

## 7. Errors

| Message | Fix |
|---|---|
| `Invalid configuration (NoSuchBucket)` / `Not found (ContainerNotFound)` | Check the bucket, container or region in `vfs.toml` |
| `Access denied (…)` | Missing permission, or expired SAS token |
| `failed to load signing credential` | Log in again (`aws sso login`, `gcloud auth application-default login`); Azure: use a SAS token |
| `send http request: …` | Offline, or a wrong `endpoint` |
| `Failed to parse config` | Quote every value |

Full errors: run with `YAZI_LOG=debug`, then check `~/.local/state/yazi/yazi.log`.
