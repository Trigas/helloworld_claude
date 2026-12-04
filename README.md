# helloworld_claude

A small sandbox for learning to build things with [Claude Code](https://claude.com/claude-code), one small step at a time.

It serves a **Hello, World!** page with nginx on this Mac. It works in two modes:

- **HTTP:** `http://hello.test:8080`, no setup beyond nginx. Used until a certificate exists.
- **HTTPS:** `https://<your-name>.duckdns.org:8443`, with a **real, free Let's Encrypt certificate**, so there are no browser warnings, even though the server only runs on your own machine. Once a certificate exists, `http://hello.test:8080` redirects here.

The nginx setup follows current security best practices (see [Security](#security)). Everything nginx needs stays inside this folder, and everything secret stays outside it.

## Current setup

The project's own installation, on the owner's Mac:

| | |
|---|---|
| **Live address** | [https://trigas-hello.duckdns.org:8443](https://trigas-hello.duckdns.org:8443) (works only on the Mac running it) |
| **Mode** | HTTPS, with HTTP redirecting to it |
| **Certificate** | Let's Encrypt (issuer `YE2`), ECDSA P-256, for `trigas-hello.duckdns.org` |
| **Issued / expires** | 4 Dec 2026 / **3 Mar 2027** |
| **Renew from** | 1 Feb 2027 (`./cert.sh renew`, which does nothing before then) |
| **DNS** | DuckDNS record `trigas-hello` → `127.0.0.1` |
| **Verified** | Trusted certificate (verify code 0), TLS 1.3, HTTP/2, `X25519MLKEM768` key exchange |

`trigas-hello.duckdns.org` points to `127.0.0.1`, which always means "the computer you're on", so the link opens nothing on any other machine. To run your own copy, follow [HTTPS with a real, free certificate](#https-with-a-real-free-certificate) with your own DuckDNS name.

### History

| Date | Change |
|---|---|
| 3 Dec 2026 | Hello World page served by nginx at `http://hello.test:8080` |
| 3 Dec 2026 | Published on GitHub; GitHub Pages site turned on |
| 4 Dec 2026 | nginx hardened; HTTPS added with a DuckDNS name and a Let's Encrypt certificate |

## What's inside

```
helloworld_claude/
├── README.md                  # this file (also the GitHub Pages home page)
├── _config.yml                # Jekyll settings for GitHub Pages
├── serve.sh                   # start / stop / reload / status / test nginx
├── cert.sh                    # get and renew the HTTPS certificate
├── scripts/common.sh          # settings shared by the two scripts
├── nginx/
│   ├── nginx.conf             # main config: limits, timeouts, logging
│   ├── snippets/
│   │   ├── tls.conf           # TLS versions, ciphers, key exchange
│   │   ├── security-headers.conf
│   │   └── static-site.conf   # what is served, and how
│   └── templates/             # the HTTP and HTTPS sites; serve.sh fills them in
└── site/                      # the web pages
    ├── index.html
    ├── 404.html
    └── style.css
```

Stored outside the repo, never committed:

| Path | What |
|---|---|
| `~/.config/helloworld_claude/duckdns.env` | Your DuckDNS name and token (private, `chmod 600`) |
| `~/.config/helloworld_claude/letsencrypt/` | Your certificate and its private key |
| `nginx/logs/`, `nginx/run/` | Logs, process file and the generated site config (git-ignored) |

## Quick start: HTTP

**Needs:** [Homebrew](https://brew.sh), nginx and [uv](https://docs.astral.sh/uv/).

```bash
brew install nginx uv
echo "127.0.0.1 hello.test" | sudo tee -a /etc/hosts    # one time: hostname → this Mac
./serve.sh start                                         # → http://hello.test:8080
```

## HTTPS with a real, free certificate

### Why not just a certificate for `hello.test`?

Public certificate authorities only certify names that you can **prove you own on the public internet**. Nobody owns `hello.test`, so no real certificate can ever be issued for it. A self-signed certificate, or one from your own local CA such as `mkcert`, avoids that, but only *your* Mac trusts it.

The solution has three parts:

1. **A real domain name, for free:** [DuckDNS](https://www.duckdns.org) gives you a subdomain like `trigas-hello.duckdns.org`.
2. **Proof of ownership through DNS (the "DNS-01 challenge"):** Let's Encrypt asks you to publish a secret text (TXT) record for the name. DuckDNS lets a script do that through its API. The server is never contacted, so **nothing has to be open to the internet.**
3. **The name points to `127.0.0.1`:** the DuckDNS record is set to "this machine", so the name works on your Mac without editing `/etc/hosts`.

The certificate is real and publicly trusted. It is valid for 90 days and renewed with one command.

### One-time setup

1. **Get a DuckDNS name.** Sign in at [duckdns.org](https://www.duckdns.org) (with GitHub, Google, etc.), add a subdomain (e.g. `trigas-hello`), and copy your **token** from the top of the page.

2. **Save them privately:**

   ```bash
   ./cert.sh setup      # creates ~/.config/helloworld_claude/duckdns.env (chmod 600)
   ```

   Then fill in the file:

   ```ini
   DUCKDNS_SUBDOMAIN=trigas-hello
   DUCKDNS_TOKEN=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
   ```

   The token controls your DuckDNS names. Never commit it, paste it in chat, or put it in a URL you share.

3. **Point the name at this Mac, get the certificate, start HTTPS:**

   ```bash
   ./cert.sh dns            # DuckDNS record → 127.0.0.1
   ./cert.sh issue --test   # optional dry run against Let's Encrypt's test server
   ./cert.sh issue          # the real certificate (takes about 1–2 minutes)
   ./serve.sh start         # → https://trigas-hello.duckdns.org:8443
   ```

`./cert.sh issue --test` gets a certificate from the *test* server, which browsers don't trust. Run the plain `./cert.sh issue` afterwards to get the real one; it removes the test certificate automatically.

### Renewing

Let's Encrypt certificates last 90 days. Renew any time; it only does something within 30 days of expiry, then reloads nginx:

```bash
./cert.sh status    # who issued it and when it expires
./cert.sh renew
```

### Commands

| Command | What it does |
|---|---|
| `./serve.sh start` | Start, or reload if already running. HTTPS if a certificate exists, otherwise HTTP |
| `./serve.sh start http` / `https` | Force a mode |
| `./serve.sh stop` / `reload` / `status` | Stop / reload config / show mode and process |
| `./serve.sh test` | Check the nginx config without starting |
| `./cert.sh setup` / `dns` / `issue` / `renew` / `status` | See above |

Ports can be changed with `HTTP_PORT=… HTTPS_PORT=… ./serve.sh start` (defaults: 8080 and 8443).

### Troubleshooting

- **The browser can't find `<name>.duckdns.org`:** some routers block DNS answers that point to `127.0.0.1` ("DNS rebinding protection"). Fix it for this Mac with `echo "127.0.0.1 <name>.duckdns.org" | sudo tee -a /etc/hosts`.
- **`issue` fails at the DNS step:** DuckDNS can be slow to publish records. Wait a few minutes and try again.
- **Too many attempts:** Let's Encrypt limits how many certificates you can request. Test with `--test` first.

## Security

What the setup does, and why:

### Network

- **Listens on `127.0.0.1` only:** nothing on your network or the internet can reach the server.
- **Never runs as root:** high ports (8080/8443) need no admin rights, and the scripts refuse to run as root.
- **Unknown hostnames are rejected:** HTTP requests for any other name are dropped without a reply (`return 444`). HTTPS connections for any other name have the TLS handshake refused (`ssl_reject_handshake`), so the certificate isn't handed to scanners.

### TLS (HTTPS)

- **TLS 1.2 and 1.3 only:** TLS 1.0 and 1.1 are broken and disabled.
- **Strong ciphers only:** forward-secret, authenticated ciphers, based on [Mozilla's "intermediate" profile](https://ssl-config.mozilla.org).
- **Post-quantum key exchange:** `X25519MLKEM768` is offered first, which protects traffic against "record now, decrypt later" attacks by future quantum computers.
- **ECDSA certificate key:** smaller and faster than RSA.
- **No session tickets:** they weaken forward secrecy. Sessions use a server-side cache instead.
- **No OCSP stapling:** Let's Encrypt shut down its OCSP service in 2025.
- **HTTP/2 on, and every HTTP request redirects to HTTPS.**

### Response headers

| Header | Protects against |
|---|---|
| `Strict-Transport-Security` | Downgrade to HTTP. The browser uses HTTPS only for 1 year (HTTPS mode only) |
| `Content-Security-Policy` | Injected scripts and content: only this site's CSS and images may load, and no scripts, forms or frames |
| `X-Frame-Options: DENY` | Clickjacking (the page being framed by another site) |
| `X-Content-Type-Options: nosniff` | Browsers guessing file types |
| `Referrer-Policy: no-referrer` | Leaking your URLs to other sites |
| `Permissions-Policy` | Camera, microphone, location and payment access |
| `Cross-Origin-Opener/Resource-Policy` | Other sites interacting with or embedding these pages |

The CSS is in its own file instead of inline, which is what lets the Content-Security-Policy stay this strict.

### Requests

- **Only `GET` and `HEAD`:** other methods get `403`.
- **Hidden files are never served:** `.git`, `.env` and similar get `403`.
- **Small limits and short timeouts:** request bodies are capped at 1 KB and timeouts are 10 s, which limits slow-client and oversized-request attacks.
- **Rate limiting:** 10 requests per second per client (bursts of 20), and 20 connections per client. Extra requests get `429`.
- **No version leak:** the `Server` header and error pages show `nginx` with no version (`server_tokens off`). There are no directory listings, and the 404 page is custom.
- **No following symlinks to files you don't own:** `disable_symlinks if_not_owner`.

### Secrets and supply chain

- **The DuckDNS token and the certificate's private key live outside the repo,** readable only by you (`chmod 600` / `700`).
- **The settings file is parsed, never executed,** and every value is checked before it goes into the nginx config.
- **The token is never on a command line:** it goes to certbot through an environment variable, and to the DuckDNS API through `curl`'s stdin, so it can't be seen with `ps` or in shell history.
- **certbot runs through `uvx` with pinned versions** (`certbot==5.10.0`, `certbot-dns-duckdns==1.10.0`). Nothing is installed globally, and upgrades only happen on purpose.

### Checking it yourself

```bash
curl -sI https://<name>.duckdns.org:8443/                 # headers
openssl s_client -connect 127.0.0.1:8443 -servername <name>.duckdns.org </dev/null | grep -E 'Protocol|group'
brew install testssl && testssl <name>.duckdns.org:8443   # full TLS audit
```

Online scanners such as SSL Labs can't test this server, because it isn't reachable from the internet. That's by design.

## Project website

This README is also published as the project's website with GitHub Pages: [trigas.github.io/helloworld_claude](https://trigas.github.io/helloworld_claude/). The Hello World page is there too, under `/site/`. To change the website, edit this README or `_config.yml` and push. GitHub rebuilds it within a minute or two.

## Working on the project

- **Python:** always use [uv](https://docs.astral.sh/uv/) (`uv run`, `uv add`, `uvx`, `uv tool install`), never `pip`.
- **Keep the repo in sync:** check the state before starting work, and push after each change:

```bash
git status                 # anything uncommitted?
git pull --rebase          # get the latest from GitHub
git add -A && git commit -m "describe the change"
git push                   # send it to GitHub
```

## Ideas for next steps

- Renew the certificate automatically (a `launchd` job running `./cert.sh renew` weekly)
- Run the same page in a container with OrbStack
- Add a small Python API (with uv) behind nginx as a reverse proxy
