# openclaw-mac-mini-server

[Русская версия](README.ru.md)

**Run OpenClaw 24/7 on a Mac mini without silent overnight outages.**

```bash
bash skills/openclaw-mac-mini-server/scripts/mac_server_check.sh
```

```text
== Power
OK    system sleep disabled
OK    restarts after power loss
== Login after reboot
OK    automatic login as <user>
== OpenClaw gateway
OK    gateway running
WARN  gateway service uses Node from nvm; a Node upgrade or nvm change can break it after a reboot
      fix: install a system Node 22.19+/24 (brew install node@24), then: openclaw doctor --repair
...
Summary: 0 fail, 2 warn
```

The check is read-only and needs no sudo. It covers:

- **sleep and power**: `sleep 0`, `autorestart 1`, `womp`, `disksleep`. A Mac that "never sleeps" often stays awake only while an app holds an assertion;
- **login after reboot**: FileVault and automatic login, because LaunchAgents such as the gateway and your pipelines start only after a login;
- **OpenClaw gateway**: running, KeepAlive, a Node path from nvm that breaks after upgrades, plaintext secrets in `openclaw.json`;
- **disk and logs**: free space, log files over 1 GB, session pile-up;
- **your LaunchAgents**: loaded state and last exit code.

Every finding prints the exact fix. The [SKILL.md](skills/openclaw-mac-mini-server/SKILL.md) teaches your agent to run it, explain the results and apply fixes only with your OK, and it adds LaunchAgent rules for your own automations: absolute paths, no background children, `StartInterval` instead of LLM cron.

Tested on macOS 26 with OpenClaw 2026.6.1 on a Mac mini M1.

## More OpenClaw tools

- [openclaw-telegram-triggers](https://github.com/acidyards/openclaw-telegram-triggers): run scripts on Telegram channel messages and slash commands with zero LLM tokens
- [openclaw-browser-maintenance](https://github.com/acidyards/openclaw-browser-maintenance): scheduled, job-safe restart and cleanup of the OpenClaw browser
- [openclaw-risk-governor](https://github.com/acidyards/openclaw-risk-governor): daily and weekly loss limits and a kill switch for trading and betting agents
- [openclaw-token-audit](https://github.com/acidyards/openclaw-token-audit): find what makes an idle agent spend tokens
- [openclaw-mac-mini-server](https://github.com/acidyards/openclaw-mac-mini-server): health check for a Mac that runs OpenClaw 24/7

## License

[MIT-0](LICENSE)
