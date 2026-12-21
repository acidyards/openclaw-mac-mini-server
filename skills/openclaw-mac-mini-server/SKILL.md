---
name: openclaw-mac-mini-server
description: Run OpenClaw 24/7 on a Mac mini or another headless Mac without silent outages. A read-only health check covers sleep and auto-restart after power loss, FileVault and auto-login, the gateway LaunchAgent and its nvm Node path, plaintext secrets, disk space, runaway logs and failing LaunchAgents, and each finding comes with the exact fix. Use it when setting up a Mac as an always-on OpenClaw host, or when the agent "stopped working overnight".
version: 0.1.0
metadata:
  openclaw:
    emoji: "🖥️"
    os: ["darwin"]
    requires:
      bins: ["bash", "pmset", "launchctl"]
    envVars:
      - name: OPENCLAW_BIN
        required: false
        description: Path to the openclaw CLI if it is not on PATH.
      - name: OPENCLAW_HOME
        required: false
        description: OpenClaw state folder. The default is ~/.openclaw.
    homepage: https://github.com/acidyards/openclaw-mac-mini-server
---

# OpenClaw on a Mac mini, always on

Use this skill to set up or diagnose a Mac that hosts OpenClaw and its automations around the clock. Every item below caused a real outage on a production Mac mini.

## 1. Run the check (read-only, no sudo)

```bash
bash scripts/mac_server_check.sh            # or: --openclaw ~/.nvm/versions/node/v22.22.0/bin/openclaw
```

Each line is `OK`, `WARN` or `FAIL`, followed by the fix. The exit code is non-zero if anything fails. Show the user the summary, and **ask before you run any fix**: most fixes need sudo or change system settings.

## 2. What it checks and why

| Check | Failure mode it prevents | Fix |
|---|---|---|
| `pmset sleep 0` | The Mac stays awake only while some app holds a sleep assertion (Caffeine, screen sharing, an open session). When that app quits, the Mac sleeps and automations stop | `sudo pmset -a sleep 0` |
| `autorestart 1` | After a power cut the Mac stays off | `sudo pmset -a autorestart 1` |
| `womp 1`, `disksleep 0` | No wake over the network, and slow first disk access | `sudo pmset -a womp 1 disksleep 0` |
| FileVault and automatic login | After a reboot, LaunchAgents (gateway, pipelines) run only after a user logs in. With FileVault the Mac waits at the unlock screen | Log in remotely after outages, or turn FileVault off and enable automatic login. This is a security trade-off, so let the user decide |
| Gateway running and KeepAlive | The gateway crashed and was not restarted | `openclaw gateway install`, `openclaw gateway start` |
| Gateway Node from nvm | After `nvm` changes or Node upgrades, the LaunchAgent points to a missing binary | Install a system Node (`brew install node@24`), then `openclaw doctor --repair` |
| Plaintext secrets | The bot token and gateway token sit in `openclaw.json`, so backups and screenshots leak them | `openclaw secrets configure`, `openclaw secrets apply`, `openclaw secrets audit --check` |
| Free disk, logs over 1 GB | A single log grew 0.9 GB a day by listing every skipped item each minute, and the disk filled up | Rotate by size and log one summary line per run |
| Your LaunchAgents | A job is not loaded, or keeps exiting with an error | `launchctl bootstrap gui/$(id -u) <plist>` and read its stderr log |

## 3. LaunchAgent rules for your own automations

- Put absolute paths in `ProgramArguments` and `EnvironmentVariables`. launchd does not read your shell profile, so `node` and `openclaw` from nvm are not on its PATH.
- launchd kills background children when a job exits. Do the work, including gzip of rotated logs, in the foreground.
- `StartInterval 60` plus `RunAtLoad true` gives a once-a-minute tick that survives reboots, after login. Use it instead of OpenClaw cron, which spends tokens on every run.
- Check a job with `launchctl print gui/$(id -u)/<label> | grep -E 'state|runs|last exit'`.

## 4. After an outage

1. Run `bash scripts/mac_server_check.sh`.
2. Use `pmset -g log | grep -E "Sleep|Wake|Shutdown" | tail -20` to see when the Mac slept or lost power.
3. Pipelines that drop stale input (for example signals older than 5 minutes) will skip everything from the downtime. That is expected, but tell the user how many items were skipped.
