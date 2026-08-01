# Codex Dashboard

A private, single-owner Rails interface for running local Codex tasks against repositories already present on a server. It uses the official `codex app-server` JSONL protocol over a local subprocess; the transport is never exposed to the browser.

## What it does

- Keeps an explicit allowlist of repository directories.
- Starts Codex threads and follow-up turns with workspace-scoped write access.
- Shows the thread as a chronological proof of messages, commands, file changes, and output.
- Streams live app-server events with Action Cable and Stimulus.
- Surfaces command and file-change approvals for the owner to accept or decline.
- Interrupts an active turn.
- Protects the whole dashboard with one encrypted-cookie password gate.

## Requirements

- Ruby 3.3 or newer and Bundler.
- Codex CLI installed and authenticated for the Unix account running Rails.
- SQLite development headers when compiling the `sqlite3` gem.
- HTTPS at the browser-facing edge. The production login cookie is `Secure`.

On Arch Linux, the base packages are typically:

```sh
sudo pacman -S --needed base-devel ruby sqlite
gem install bundler
```

Install and authenticate Codex CLI separately, then check that the service account can run:

```sh
codex app-server --listen stdio://
```

Press `Ctrl-C` after it starts successfully.

## Local setup

```sh
bundle install
bin/rails db:prepare
DASHBOARD_PASSWORD='choose-a-password' bin/dev
```

Open `http://localhost:3000`. In development and test only, the password defaults to `codex` when `DASHBOARD_PASSWORD` is absent.

If `foreman` is not installed, run these in two terminals:

```sh
bin/rails tailwindcss:watch
bin/rails server
```

## Production setup on one Arch server

Keep this app and each repository owned by a dedicated, unprivileged Unix account. Codex inherits that account's filesystem permissions, so the OS remains the outer security boundary.

```sh
RAILS_ENV=production bundle install
RAILS_ENV=production bin/rails assets:precompile
RAILS_ENV=production bin/rails db:prepare
```

Set these environment variables in a root-readable service environment file:

```dotenv
RAILS_ENV=production
DASHBOARD_PASSWORD=replace-with-a-long-random-password
RAILS_MASTER_KEY=copy-from-config-master-key
CODEX_BIN=/usr/local/bin/codex
RAILS_MAX_THREADS=3
WEB_CONCURRENCY=1
```

Keep `WEB_CONCURRENCY=1`: the app-server subprocess and its in-memory request routing are intentionally owned by one Rails process. Multiple Puma threads are supported.

Copy and adjust [`config/deploy/codex-dashboard.service.example`](config/deploy/codex-dashboard.service.example), then enable it:

```sh
sudo cp config/deploy/codex-dashboard.service.example /etc/systemd/system/codex-dashboard.service
sudo systemctl daemon-reload
sudo systemctl enable --now codex-dashboard
```

The example listens only on `127.0.0.1:3000`. Put Tailscale Serve, Caddy, nginx, or another HTTPS reverse proxy in front of it; do not expose Puma or the app-server transport directly to the public internet.

## Operations

Run migrations after each deploy:

```sh
RAILS_ENV=production bin/rails db:prepare
sudo systemctl restart codex-dashboard
```

The SQLite database lives under `storage/`; back up that directory together with your Rails master key. Repository contents are not stored in the dashboard database.

Run the verification suite with:

```sh
bin/rails test
bin/rubocop
bin/brakeman --no-pager
```

## Security boundaries

This is deliberately a one-owner application. It does not provide per-user isolation, repository cloning, or a hardened multi-tenant execution sandbox. Add only trusted repository paths, use HTTPS and a private network, run as an unprivileged service account, and keep Codex approvals enabled.
