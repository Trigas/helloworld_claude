# helloworld_claude

A small sandbox for learning to build things with [Claude Code](https://claude.com/claude-code), one small step at a time.

| Link | Address |
| --- | --- |
| 🌍 **Project website** (GitHub Pages) | **[https://trigas.github.io/helloworld_claude/](https://trigas.github.io/helloworld_claude/)** |
| 👋 **Hello World page** on the website | [https://trigas.github.io/helloworld_claude/site/](https://trigas.github.io/helloworld_claude/site/) |
| 🐙 **Source code** | [https://github.com/Trigas/helloworld_claude](https://github.com/Trigas/helloworld_claude) |
| 🔒 **Local HTTPS server** (only on the owner's Mac) | [https://trigas-hello.duckdns.org:8443](https://trigas-hello.duckdns.org:8443) |
| 🌀 **Hidden page**, rendered by Python (only on the owner's Mac) | [https://trigas-hello.duckdns.org:8443/twilight](https://trigas-hello.duckdns.org:8443/twilight) |

It serves a **Hello, World!** page with nginx on this Mac, plus a hidden page, `/twilight`, that a small Python app behind nginx renders on every visit. It works in two modes:

- **HTTP:** `http://hello.test:8080`, no setup beyond nginx. Used until a certificate exists.
- **HTTPS:** `https://<your-name>.duckdns.org:8443`, with a **real, free Let's Encrypt certificate**, so there are no browser warnings, even though the server only runs on your own machine. Once a certificate exists, `http://hello.test:8080` redirects here.

The nginx setup follows current security best practices (see [Security](#security)). Everything nginx needs stays inside this folder, and everything secret stays outside it.

## Current setup

The project's own installation, on the owner's Mac:

| Item | Value |
| --- | --- |
| **Live address** | [https://trigas-hello.duckdns.org:8443](https://trigas-hello.duckdns.org:8443) (works only on the Mac running it) |
| **Mode** | HTTPS, with HTTP redirecting to it |
| **Certificate** | Let's Encrypt (issuer `YE2`), ECDSA P-256, for `trigas-hello.duckdns.org` |
| **Issued / expires** | 4 Dec 2026 / **3 Mar 2027** |
| **Renew from** | 1 Feb 2027 (`./cert.sh renew`, which does nothing before then) |
| **DNS** | DuckDNS record `trigas-hello` → `127.0.0.1` |
| **Verified** | Trusted certificate (verify code 0), TLS 1.3, HTTP/2, `X25519MLKEM768` key exchange |
| **Python app** | FastAPI + uvicorn (Python 3.12, managed by uv) on a private Unix socket, behind nginx |

`trigas-hello.duckdns.org` points to `127.0.0.1`, which always means "the computer you're on", so the link opens nothing on any other machine. To run your own copy, follow [HTTPS with a real, free certificate](#https-with-a-real-free-certificate) with your own DuckDNS name.

### History

| Date | Change |
| --- | --- |
| 3 Dec 2026 | Hello World page served by nginx at `http://hello.test:8080` |
| 3 Dec 2026 | Published on GitHub; GitHub Pages site turned on |
| 4 Dec 2026 | nginx hardened; HTTPS added with a DuckDNS name and a Let's Encrypt certificate |
| 4 Dec 2026 | Visual walkthrough diagrams added |
| 4 Dec 2026 | Python app (uv + FastAPI) behind nginx as a reverse proxy; hidden `/twilight` page |
| 4 Dec 2026 | Reverse proxy hardened: allowlist, header sanitising, stricter limits, locked-down app; `scripts/check-proxy.sh` |

## How it was built: a visual walkthrough

Six diagrams explaining what was done and how the pieces fit together. Colours: 🟦 runs on your Mac · 🟪 internet services · 🟩 allowed · 🟥 blocked · 🟨 steps you did yourself.

### 1 · The steps, in order

Claude Code did every blue step. The two amber steps needed you, because they involve signing in to an account.

```mermaid
%%{init: {"theme":"neo","look":"neo"}}%%
flowchart TB
  subgraph P1["① Hello World"]
    direction LR
    A1["🍺 brew install nginx"] --> A2["📄 page + nginx.conf"] --> A3["▶️ serve.sh · tested"]
  end
  subgraph P2["② GitHub"]
    direction LR
    B1["🔑 gh auth login"] --> B2["🐙 git init · commit"] --> B3["☁️ gh repo create · push"]
  end
  subgraph P3["③ Website"]
    direction LR
    C1["📝 README + _config.yml"] --> C2["🔓 repo made public"] --> C3["🌍 GitHub Pages on"]
  end
  subgraph P4["④ Hardening"]
    direction LR
    D1["🛡️ TLS · headers · limits"] --> D2["🧪 test with throwaway cert"] --> D3["📚 README security docs"]
  end
  subgraph P5["⑤ Real HTTPS"]
    direction LR
    E1["🦆 DuckDNS name + token"] --> E2["🔁 DNS → 127.0.0.1"] --> E3["🧪 staging cert"] --> E4["🔒 real cert · HTTPS on"]
  end
  subgraph P6["⑥ Python app"]
    direction LR
    F1["🐍 uv init · FastAPI"] --> F2["🔀 nginx reverse proxy"] --> F3["🌀 /twilight page · tested"]
  end
  P1 ==> P2 ==> P3 ==> P4 ==> P5 ==> P6
  classDef you fill:#fffbeb,stroke:#fbbf24,color:#78350f,stroke-width:1.5px
  classDef claude fill:#eff6ff,stroke:#60a5fa,color:#1e3a8a,stroke-width:1.5px
  class A1,A2,A3,B2,B3,C1,C2,C3,D1,D2,D3,E2,E3,E4,F1,F2,F3 claude
  class B1,E1 you
```

### 2 · Architecture: what runs where

Everything that serves the page runs on your Mac. The internet is only used to prove you own the name (DuckDNS and Let's Encrypt) and to publish the code (GitHub). Secrets (pink) live outside the repo.

```mermaid
%%{init: {"theme":"neo","look":"neo"}}%%
flowchart TB
  subgraph MAC["💻 Your Mac — everything runs on 127.0.0.1"]
    direction LR
    BROWSER["🌐 Browser"] == "HTTPS · TLS 1.3" ==> NGINX["⚙️ nginx<br/>:8080 → :8443"]
    NGINX --> SITE["📄 site/<br/>index.html · style.css"]
    NGINX -. "reads cert" .-> SECRETS["🔐 ~/.config/helloworld_claude<br/>DuckDNS token · TLS key"]
    CERTSH["🤖 cert.sh<br/>certbot via uvx"] -. "saves cert" .-> SECRETS
  end
  subgraph NET["☁️ Internet — free public services"]
    direction LR
    DUCK["🦆 DuckDNS<br/>trigas-hello → 127.0.0.1"]
    LE["🔒 Let's Encrypt<br/>certificate authority"]
    GH["🐙 GitHub<br/>repo + Pages website"]
  end
  BROWSER -- "DNS lookup" --> DUCK
  CERTSH -- "TXT record" --> DUCK
  CERTSH -- "DNS-01 challenge" --> LE
  SITE -. "git push" .-> GH
  classDef cloud fill:#f5f3ff,stroke:#a78bfa,color:#4c1d95,stroke-width:1.5px
  classDef local fill:#eff6ff,stroke:#60a5fa,color:#1e3a8a,stroke-width:1.5px
  classDef secret fill:#fdf2f8,stroke:#f472b6,color:#831843,stroke-width:1.5px
  class DUCK,LE,GH cloud
  class BROWSER,NGINX,SITE,CERTSH local
  class SECRETS secret
```

### 3 · The trick: a public name that points back to your own Mac

`127.0.0.1` is the **loopback** address: on every computer it means "this computer". Normally a public DNS name points to a server's internet address. Here the DuckDNS record is deliberately set to `127.0.0.1`.

- **For your Mac:** the public name `trigas-hello.duckdns.org` leads straight back to the nginx running on it, without editing `/etc/hosts` and without opening anything to the internet.
- **For Let's Encrypt:** the name is real and publicly registered, so it will certify it.
- **For everyone else:** the name also leads back to *their own* computer, so nobody else can ever reach your server through it.

For `hello.test` the same "this computer" answer comes from a line in `/etc/hosts` instead (`127.0.0.1 hello.test`). Your Mac checks that file first, before asking public DNS.

```mermaid
%%{init: {"theme":"neo","look":"neo"}}%%
flowchart TB
  B["🌐 Browser asks:<br/>where is<br/>trigas-hello.duckdns.org?"]
  B --> H{"📝 /etc/hosts<br/>has it?"}
  H -- "yes, e.g. hello.test<br/>(added with sudo)" --> LO
  H -- "no" --> DNS["🦆 Public DNS<br/>DuckDNS A record<br/>= 127.0.0.1"]
  DNS -- "answer: 127.0.0.1" --> LO["🔁 127.0.0.1 = loopback<br/>always means<br/>THIS computer"]
  LO --> NG["⚙️ nginx<br/>listens only on 127.0.0.1"]
  NG --> OK["✅ Trusted padlock<br/>real cert for a<br/>real public name"]
  X["🧑‍💻 Anyone else<br/>looks up the name"] -. "same answer:<br/>127.0.0.1" .-> XX["❌ reaches THEIR<br/>own machine,<br/>never yours"]
  classDef cloud fill:#f5f3ff,stroke:#a78bfa,color:#4c1d95,stroke-width:1.5px
  classDef local fill:#eff6ff,stroke:#60a5fa,color:#1e3a8a,stroke-width:1.5px
  classDef good fill:#f0fdf4,stroke:#4ade80,color:#14532d,stroke-width:1.5px
  classDef bad fill:#fef2f2,stroke:#f87171,color:#7f1d1d,stroke-width:1.5px
  class DNS cloud
  class B,H,LO,NG local
  class OK good
  class X,XX bad
```

To set or check the record yourself:

```bash
./cert.sh dns                                  # DuckDNS API: set the A record to 127.0.0.1
dig +short trigas-hello.duckdns.org            # → 127.0.0.1 (public DNS)
dscacheutil -q host -a name trigas-hello.duckdns.org   # what this Mac actually resolves
```

### 4 · Getting the certificate (DNS-01 challenge)

Let's Encrypt never connects to your Mac. It only checks a temporary DNS record that `cert.sh` publishes through the DuckDNS API.

```mermaid
%%{init: {"theme":"neo","look":"neo"}}%%
sequenceDiagram
  autonumber
  box rgba(56,189,248,0.10) 💻 Your Mac
    participant C as 🤖 cert.sh + certbot
  end
  box rgba(167,139,250,0.10) ☁️ Internet
    participant LE as 🔒 Let's Encrypt
    participant D as 🦆 DuckDNS
  end
  C->>LE: Certificate for trigas-hello.duckdns.org, please
  LE-->>C: Prove you own it: publish this secret in DNS
  C->>D: Set TXT record (API + 🔐 token)
  Note over C,D: wait 60 s for DNS to spread
  C->>LE: Ready, check now
  LE->>D: Look up the TXT record
  D-->>LE: secret value ✔
  LE-->>C: ✅ Signed certificate (90 days)
  C->>D: Remove the TXT record
  Note over C: Your Mac was never contacted:<br/>no open ports needed
```

### 5 · A request through the security layers

Every request passes these checks in nginx. Only a normal page request gets through, and it gets the security headers.

```mermaid
%%{init: {"theme":"neo","look":"neo"}}%%
flowchart TB
  REQ(["🌐 Request"]) --> PORT{"Which port?"}
  PORT -- ":8080 HTTP" --> H1{"Known name?"}
  H1 -- no --> X444["⛔ 444 · connection dropped"]
  H1 -- yes --> R301["↪️ 301 · redirect to HTTPS"]
  PORT -- ":8443 HTTPS" --> SNI{"Known name?"}
  SNI -- no --> XTLS["⛔ TLS handshake refused"]
  SNI -- yes --> TLS["🔒 TLS 1.2/1.3<br/>X25519MLKEM768"]
  TLS --> RATE{"Over 10 req/s?"}
  RATE -- yes --> X429["⛔ 429 · too many requests"]
  RATE -- no --> METH{"GET or HEAD?"}
  METH -- no --> X403["⛔ 403 · method blocked"]
  METH -- yes --> HID{"Hidden file?<br/>.env .git …"}
  HID -- yes --> X403B["⛔ 403 · denied"]
  HID -- no --> FILE{"File exists?"}
  FILE -- no --> R404["📄 custom 404"]
  FILE -- yes --> OK["✅ 200 + security headers<br/>HSTS · CSP · nosniff · no-referrer"]
  classDef local fill:#eff6ff,stroke:#60a5fa,color:#1e3a8a,stroke-width:1.5px
  classDef good fill:#f0fdf4,stroke:#4ade80,color:#14532d,stroke-width:1.5px
  classDef bad fill:#fef2f2,stroke:#f87171,color:#7f1d1d,stroke-width:1.5px
  classDef info fill:#f5f3ff,stroke:#a78bfa,color:#4c1d95,stroke-width:1.5px
  class REQ,PORT,H1,SNI,TLS,RATE,METH,HID,FILE local
  class OK good
  class X444,XTLS,X429,X403,X403B bad
  class R301,R404 info
```

### 6 · The hidden page: nginx as a reverse proxy

nginx serves the ordinary files itself. For `/twilight` it passes the request to the Python app over a private Unix socket, a file only you can open, so the app has no network port at all. The answer goes back through nginx, which adds HTTPS and the security headers.

```mermaid
%%{init: {"theme":"neo","look":"neo"}}%%
sequenceDiagram
  autonumber
  participant B as 🌐 Browser
  participant N as ⚙️ nginx :8443
  participant P as 🐍 Python app<br/>(api.sock)
  B->>N: GET / (or /style.css)
  N-->>B: 📄 file from site/, served directly
  B->>N: GET /twilight
  Note over N: HTTPS, rate limit,<br/>GET only, exact path
  N->>P: GET /twilight (via Unix socket)
  P-->>N: HTML rendered now,<br/>with the current time
  N-->>B: 🌀 page + security headers
  Note over B,P: If the app is down, nginx shows<br/>a friendly "not running" page (502)
```

## What's inside

```text
helloworld_claude/
├── README.md                  # this file (also the GitHub Pages home page)
├── _config.yml                # Jekyll settings for GitHub Pages
├── serve.sh                   # start / stop / status nginx and the Python app
├── cert.sh                    # get and renew the HTTPS certificate
├── scripts/
│   ├── common.sh              # settings shared by serve.sh and cert.sh
│   └── check-proxy.sh         # probes the reverse proxy for weaknesses
├── api/                       # the Python app (a uv project)
│   ├── pyproject.toml, uv.lock
│   ├── src/hello_api/
│   │   ├── app.py             # FastAPI app: /twilight and /api/health
│   │   └── twilight.html      # the hidden page's template
│   └── tests/test_app.py      # run with: cd api && uv run pytest
├── nginx/
│   ├── nginx.conf             # main config: limits, timeouts, logging
│   ├── snippets/
│   │   ├── tls.conf           # TLS versions, ciphers, key exchange
│   │   ├── security-headers.conf
│   │   ├── static-site.conf   # what is served, and how
│   │   └── proxy-api.conf     # how requests are passed to the Python app
│   └── templates/             # the HTTP and HTTPS sites; serve.sh fills them in
└── site/                      # the static files nginx serves itself
    ├── index.html, 404.html, unavailable.html
    ├── style.css
    └── twilight.css           # styles for the hidden page
```

Stored outside the repo, never committed:

| Path | What |
| --- | --- |
| `~/.config/helloworld_claude/duckdns.env` | Your DuckDNS name and token (private, `chmod 600`) |
| `~/.config/helloworld_claude/letsencrypt/` | Your certificate and its private key |
| `nginx/logs/`, `nginx/run/` | Logs (including `api.log` and `proxy.log`), process files, the app's socket and the generated site config (git-ignored) |
| `api/.venv/` | The Python app's environment, created by uv (git-ignored) |

## Quick start: HTTP

**Needs:** [Homebrew](https://brew.sh), nginx and [uv](https://docs.astral.sh/uv/).

```bash
brew install nginx uv
echo "127.0.0.1 hello.test" | sudo tee -a /etc/hosts    # one time: hostname → this Mac
./serve.sh start                                         # → http://hello.test:8080
```

`./serve.sh start` also starts the Python app; uv installs its Python and packages on the first run.

## The hidden page: a Python app behind nginx

`/twilight` isn't linked from anywhere. Open it directly and a small Python app answers with a different page: **"Hello World !!! welcome to the twilight zone"**, plus the time it was rendered, so you can see it's generated fresh on each visit.

**Why put nginx in front of Python?** nginx is the only front door. It handles HTTPS, security headers, rate limits and static files, and passes only `/twilight` and `/api/health` to Python. That's how most real web apps and AI services are deployed: the app only has to answer requests, and nginx protects it. See [diagram 6](#6--the-hidden-page-nginx-as-a-reverse-proxy).

| Path | Served by | What |
| --- | --- | --- |
| `/`, `/style.css`, … | nginx | Static files from `site/` |
| `/twilight` | Python, via nginx | The hidden page, rendered on every request (never cached) |
| `/api/health` | Python, via nginx | `{"status": "ok"}`, used by `./serve.sh status` |

**Working on the app:**

```bash
cd api
uv run pytest                 # run the tests
uv add <package>              # add a dependency
uv run hello-api              # run it alone on http://127.0.0.1:8000 for quick experiments
cd .. && ./serve.sh restart-app   # load your changes behind nginx
```

The app's log is `nginx/logs/api.log`, and nginx logs every request it passes to the app in `nginx/logs/proxy.log`. If the app isn't running or fails, nginx shows a short "not available" page instead of an error. To check the protections, run `./scripts/check-proxy.sh`.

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
| --- | --- |
| `./serve.sh start` | Start nginx and the Python app, or reload nginx if running. HTTPS if a certificate exists, otherwise HTTP |
| `./serve.sh start http` / `https` | Force a mode |
| `./serve.sh stop` / `reload` / `status` | Stop both / reload nginx config / show mode, processes and app health |
| `./serve.sh restart-app` | Restart only the Python app, after changing its code |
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
| --- | --- |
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

### The reverse proxy (nginx → Python)

nginx treats the Python app as something to protect, and also as something not to trust blindly. Settings: [nginx/snippets/proxy-api.conf](nginx/snippets/proxy-api.conf) and the `location` blocks in [static-site.conf](nginx/snippets/static-site.conf).

#### What can reach the app

- **No network port:** the app listens on a Unix socket in `nginx/run/` (folder `700`, socket `600`), so only nginx, running as you, can talk to it.
- **Allowlist of exact paths:** only `/twilight` and `/api/health` are passed on. Anything else, like `/api/other`, `/twilight/x` or `/docs`, is answered by nginx's own 404 and never reaches Python.
- **Normalised paths:** nginx forwards the exact path it matched, never the client's raw spelling, so tricks like `/api/../twilight` can't confuse the app.
- **Only `GET` and `HEAD`, with no query string and no body:** query strings are dropped and request bodies are never forwarded.

#### What the app is told

- **A fixed internal host name:** nginx always sends `Host: hello-api.internal`, and the app rejects any other (`400`). Something that bypasses nginx and talks to the socket directly is refused.
- **Who really asked:** nginx sets `X-Real-IP`, `X-Forwarded-For` and `X-Forwarded-Proto` itself, overwriting anything a client sends. Headers that some frameworks trust (`Forwarded`, `X-Forwarded-Host`, `X-Original-URL`, `X-Rewrite-URL`, and `Proxy` for the "httpoxy" attack) are removed.
- **No credentials:** `Cookie` and `Authorization` headers are never forwarded, because the app doesn't use them.

#### What comes back

- **The app can't steer nginx:** `X-Accel-*` response headers are ignored. They could otherwise make nginx serve internal files or change its limits.
- **No leaks:** the app's `Server`, `X-Powered-By` and `Set-Cookie` headers are removed. App errors (500 to 504) are replaced by nginx's own page, so a Python traceback can never reach the browser.
- **Same protection as static files:** HTTPS, HSTS and all the security headers are added by nginx. Every app response is `Cache-Control: no-store`.

#### Limits

- **Stricter rate limit for Python pages:** 5 requests per second per client (bursts of 10) and 10 connections per client, against 10/s for static files. Blocked requests never reach the app.
- **At most 20 requests to the app at once** (`max_conns`, plus uvicorn's `--limit-concurrency`).
- **Short timeouts:** nginx gives up after 2 s connecting and 10 s waiting, so a stuck app can't tie up the server. It never retries.
- **Small response buffers, never written to disk.**

#### How the app runs

- **Minimal environment:** it starts with only `HOME`, `PATH`, `LANG` and one Python setting (`env -i`), so API keys or tokens in your shell are invisible to it.
- **No core dumps** (`ulimit -c 0`), and files it creates are private (`umask 077`).
- **Nothing advertised:** no auto-generated API docs (`/docs` and `/openapi.json` are off), and no `Server` or `Date` header from uvicorn.
- **Safe output:** every value put into the page is HTML-escaped.
- **Always the current code, installed as a copy:** `serve.sh` runs `uv sync --no-editable --reinstall-package hello-api`, so the server runs exactly the code in `api/`. That also avoids a macOS quirk where files under `~/Documents` get a "hidden" flag that Python then skips.

**Visibility:** requests passed to the app are also logged to `nginx/logs/proxy.log`, with the app's status and response time.

**Check it:** `./scripts/check-proxy.sh` probes all of this against the running server (17 checks) and fails if any protection is missing.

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
- Make `/twilight` call an AI model through the Python app
