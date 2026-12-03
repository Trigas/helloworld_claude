# helloworld_claude

A small sandbox project for experimenting with [Claude Code](https://claude.com/claude-code).

## Purpose

- Try out Claude Code on a clean, low-risk codebase
- Start from a minimal "Hello, World!" and grow it step by step
- Keep notes on what works well when pairing with Claude

## Getting started

```bash
cd ~/Documents/code/helloworld_claude
claude
```

Then ask Claude to, for example, "create a hello world program in Python" and follow along.

## Project structure

```
helloworld_claude/
├── README.md          # this file
├── serve.sh           # start/stop/reload/status the nginx server
├── nginx/nginx.conf   # self-contained nginx config (logs/pid stay in nginx/)
└── site/index.html    # the Hello, World! page
```

## Running

Requires nginx (`brew install nginx`). One-time hostname setup:

```bash
echo "127.0.0.1 hello.test" | sudo tee -a /etc/hosts
```

Then:

```bash
./serve.sh start    # → http://hello.test:8080
./serve.sh stop
```

## Keeping the repo in sync

Always check the repo state and sync with GitHub regularly — before starting work and after each change:

```bash
git status                 # anything uncommitted?
git pull --rebase          # get the latest from GitHub
git add -A && git commit -m "describe the change"
git push                   # send it to GitHub
```

## Notes

- Consider running `/init` inside Claude Code to generate a `CLAUDE.md` with project context.
