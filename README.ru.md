# openclaw-mac-mini-server

[English version](README.md)

**OpenClaw круглосуточно на Mac mini без внезапных ночных остановок.**

```bash
bash skills/openclaw-mac-mini-server/scripts/mac_server_check.sh
```

Проверка только читает настройки и не требует sudo. Что она смотрит:

- **сон и питание:** `sleep 0`, `autorestart 1`, `womp`, `disksleep`. Mac, который «никогда не засыпает», часто держится только на программе, которая не даёт ему уснуть;
- **вход после перезагрузки:** FileVault и автологин. LaunchAgent'ы (gateway и ваши цепочки) стартуют только после входа пользователя;
- **gateway OpenClaw:** запущен ли, включён ли KeepAlive, не берётся ли Node из nvm (это ломается после обновлений), нет ли секретов открытым текстом в `openclaw.json`;
- **диск и логи:** свободное место, логи больше 1 ГБ, накопившиеся сессии;
- **ваши LaunchAgent'ы:** загружен ли каждый и с каким кодом завершился в последний раз.

Для каждой находки скрипт печатает точную команду исправления. [SKILL.md](skills/openclaw-mac-mini-server/SKILL.md) учит агента запускать проверку, объяснять результат и исправлять что-либо только с вашего согласия. Там же правила для собственных LaunchAgent'ов: абсолютные пути, никаких фоновых дочерних процессов, `StartInterval` вместо cron через LLM.

Проверено на macOS 26 и OpenClaw 2026.6.1 на Mac mini M1.

## Другие инструменты для OpenClaw

- [openclaw-telegram-triggers](https://github.com/acidyards/openclaw-telegram-triggers): запуск скриптов по сообщениям Telegram-канала и slash-командам без токенов LLM
- [openclaw-browser-maintenance](https://github.com/acidyards/openclaw-browser-maintenance): плановый перезапуск и очистка браузера OpenClaw без срыва задач
- [openclaw-risk-governor](https://github.com/acidyards/openclaw-risk-governor): дневной и недельный лимиты убытка и kill-switch для торговых агентов и агентов ставок
- [openclaw-token-audit](https://github.com/acidyards/openclaw-token-audit): ищет, на что агент тратит токены, когда простаивает
- [openclaw-mac-mini-server](https://github.com/acidyards/openclaw-mac-mini-server): проверка Mac, на котором OpenClaw работает круглосуточно

## Лицензия

MIT-0
