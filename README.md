# helloworld_claude

A small sandbox for learning to build things with [Claude Code](https://claude.com/claude-code), one small step at a time.

The first step is a **Hello, World! web page served by nginx** on a local hostname, `http://hello.test:8080`. Everything nginx needs (config, logs, process file) stays inside this folder, so it doesn't touch the system-wide nginx setup.

## What's inside

```
helloworld_claude/
├── README.md          # this file (also the GitHub Pages home page)
├── _config.yml        # Jekyll settings for GitHub Pages
├── serve.sh           # start / stop / reload / status the local nginx server
├── nginx/nginx.conf   # self-contained nginx config
└── site/index.html    # the Hello, World! page
```

## Run it locally (macOS)

**Needs:** [Homebrew](https://brew.sh) and nginx.

```bash
brew install nginx
```

**One-time setup:** point the hostname `hello.test` at this machine. This needs your admin password:

```bash
echo "127.0.0.1 hello.test" | sudo tee -a /etc/hosts
```

**Start and stop the server:**

```bash
./serve.sh start     # then open http://hello.test:8080
./serve.sh status
./serve.sh stop
```

Edit `site/index.html` and refresh the browser to see changes. After changing `nginx/nginx.conf`, run `./serve.sh reload`.

### Why these choices

- **`hello.test`:** the `.test` ending is reserved for local testing, so it never clashes with a real website. `.local` is avoided because macOS uses it for finding devices on the network.
- **Port 8080:** ports below 1024 (like 80) need admin rights; 8080 doesn't.
- **Local only:** the server listens on `127.0.0.1`, so other devices on your network can't reach it.

## Project website

This README is also published as the project's website with GitHub Pages, which uses Jekyll to turn it into a web page. The Hello World page is published there too, under `/site/`.

To change the website, edit this README or `_config.yml` and push. GitHub rebuilds the site within a minute or two.

## Working on the project

- **Python:** always use [uv](https://docs.astral.sh/uv/) (`uv run`, `uv add`, `uv tool install`), never `pip`.
- **Keep the repo in sync:** check the state before starting work, and push after each change:

```bash
git status                 # anything uncommitted?
git pull --rebase          # get the latest from GitHub
git add -A && git commit -m "describe the change"
git push                   # send it to GitHub
```

## Ideas for next steps

- Add a second page and link the two together
- Serve it over HTTPS with a local certificate (`mkcert`)
- Run the same page in a container with OrbStack
- Add a small Python API (with uv) behind nginx
