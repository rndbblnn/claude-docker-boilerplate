# claude-boilerplate

> Isolated, self-contained Docker environments for fully autonomous Claude Code sessions.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Docker](https://img.shields.io/badge/Docker-required-blue?logo=docker)](https://www.docker.com/)
[![Claude Code](https://img.shields.io/badge/Claude_Code-latest-blueviolet)](https://github.com/anthropics/claude-code)

The whole point of this setup is to let Claude run **fully autonomously** — no confirmation prompts, no hand-holding. You give it a task, it executes. The Docker container is the safety boundary: isolated filesystem, isolated Claude config, and a network firewall so it can't do anything outside its lane.

Once inside the container, run Claude in full autonomous mode:

```bash
claude --dangerously-skip-permissions
```

This disables all permission prompts. Claude will read files, write files, run commands, and call tools without asking. That's the intent. The container exists precisely so you can trust it with that level of access without risking your host machine.

---

## Features

- **One command launch** — `./init.sh` handles everything: build, start, update, exec
- **Project isolation** — separate Docker volumes per project for Claude config and shell history
- **Auto-updates** — Claude Code updates to latest on every launch, no image rebuilds needed
- **Network firewall** — outbound traffic locked to HTTPS + essential services (GitHub, npm, Anthropic); non-HTTP protocols blocked
- **Full autonomy ready** — designed for `claude --dangerously-skip-permissions`; the container is the sandbox
- **No VS Code required** — pure terminal, works over SSH
- **Persistent auth** — `claude login` once, persists across restarts

---

## Requirements

- [Docker](https://docs.docker.com/get-docker/) with Compose v2
- Linux host (firewall uses `iptables` inside the container)

---

## Quick start

```bash
git clone https://github.com/your-username/claude-boilerplate
cd claude-boilerplate
chmod +x init.sh
./init.sh
```

You'll be prompted for a project name. The script builds the image, starts the container, updates Claude Code, applies the firewall, and drops you into a zsh shell.

First time only — authenticate:

```bash
claude login
```

Then unleash it:

```bash
claude --dangerously-skip-permissions
```

---

## How it works

```
./init.sh
  │
  ├── prompts for project name → slugified as container + volume names
  ├── docker compose up (isolated volumes per project)
  ├── npm install -g @anthropic-ai/claude-code@latest
  ├── sudo init-firewall.sh  (iptables inside container)
  └── docker exec -it <container> zsh
```

### Firewall rules

The firewall runs inside the container and cannot affect the host. It:

| Traffic | Rule |
|---------|------|
| HTTPS (443) / HTTP (80) | ✅ allowed — full web access for docs, APIs |
| DNS (UDP 53) | ✅ allowed |
| SSH (TCP 22) | ✅ allowed |
| Host subnet | ✅ allowed |
| Everything else | ❌ blocked |

This lets Claude browse documentation and call APIs freely while blocking raw socket abuse, unexpected protocol tunneling, and non-HTTP exfiltration.

---

## Project structure

```
claude-boilerplate/
├── Dockerfile            # Node 20 + zsh + Claude Code + firewall tools
├── docker-compose.yml    # Service definition with configurable port/name
├── init.sh               # Interactive launcher
├── init-firewall.sh      # iptables firewall (runs inside container)
└── workspace/            # Bind-mounted working directory (created on first run)
```

---

## Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `CLAUDE_CODE_VERSION` | `latest` | Pin a specific Claude Code version |
| `TZ` | `UTC` | Container timezone |
| `HOST_PORT` | `5175` | Host port mapped to container port 5173 |

Set these in a `.env` file in the project root:

```env
TZ=America/New_York
HOST_PORT=5200
```

---

## Multiple projects

Each run of `./init.sh` with a different project name creates a fully independent environment:

```
my-project     → container: my-project
                 volumes:   claude-config-my-project
                            claude-history-my-project
                 workspace: ./workspace

other-project  → container: other-project
                 volumes:   claude-config-other-project
                            claude-history-other-project
                 workspace: ./workspace
```

Copy the boilerplate folder per project to get isolated workspaces with separate bind-mounted `workspace/` directories.

---

## Persistence

| Data | Where |
|------|-------|
| Claude auth & config | Docker volume `claude-config-<project>` |
| Shell history | Docker volume `claude-history-<project>` |
| Your files | `./workspace` (bind mount) |

Re-running `./init.sh` on an existing container reconnects without losing anything. To wipe and start fresh:

```bash
docker rm <project-name>
docker volume rm claude-config-<project-name> claude-history-<project-name>
```

---

## License

MIT
