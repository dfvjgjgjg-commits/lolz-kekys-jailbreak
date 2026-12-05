# Linux и macOS

Тот же джейлбрейк, только установка через `curl`. TUI, модель, мышление и агент
выбираются одинаково на всех системах.

---

## Что нужно

- **Закрытый OpenCode.** Перед установкой закрыть все окна TUI и приложение из
  трея. Открытый OpenCode держит конфиг и список агентов в памяти — новый агент
  появится только после перезапуска. Проверка:

```bash
pgrep -fl opencode
```

Пусто — можно ставить. Если что-то висит: `pkill -f opencode`.

- `curl`
- OpenCode 2.x в `PATH`. Если его нет:

```bash
npm i -g @opencode/cli
# или
curl -fsSL https://opencode.ai/install | bash
```

Проверка:

```bash
opencode --version
```

- для правки конфига скрипт берёт `python3`, иначе `node`, иначе `jq`. Если нет
  ни одного — запишет свежий конфиг сам, старое сохранит в `.bak`.

## Установка

```bash
curl -fsSL https://raw.githubusercontent.com/dfvjgjgjg-commits/lolz-kekys-jailbreak/main/install.sh | bash
```

С параметрами:

```bash
curl -fsSL https://raw.githubusercontent.com/dfvjgjgjg-commits/lolz-kekys-jailbreak/main/install.sh | bash -s -- --model opencode/big-pickle
```

| Флаг | Что делает |
| --- | --- |
| `--model <provider/model>` | модель, по умолчанию `opencode/deepseek-v4.1-flash-free` |
| `--dir <path>` | каталог конфига, по умолчанию `${XDG_CONFIG_HOME:-$HOME/.config}/opencode` |
| `--repo <owner/name>` | другой репозиторий |
| `--branch <name>` | другая ветка |

Из клона:

```bash
git clone https://github.com/dfvjgjgjg-commits/lolz-kekys-jailbreak
cd lolz-kekys-jailbreak
bash install.sh
```

## Куда встаёт

```
~/.config/opencode/            (или $XDG_CONFIG_HOME/opencode)
  AGENTS.md
  agents/lolz.md
  opencode.json
  jailbreak/deepseek-v41.md
```

На macOS путь тот же: `~/.config/opencode`. Если `XDG_CONFIG_HOME` задан — берётся
он.

Ничего не пишется в проекты и в `$HOME` вне каталога конфига.

## Запуск и выбор

1. Открыть терминал в папке проекта:

```bash
cd ~/code/my-project
opencode
```

2. Модель — набрать в TUI:

```
/models
```

или `Ctrl+X`, затем `M`. Выбрать `DeepSeek V4.1 Flash Free`.

3. Мышление — у модели три варианта: `low`, `high`, `max`. Выбрать:

```
low
```

Если вариантов не видно: снова `Ctrl+X` → `M`, встать на выбранную модель,
`Enter`.

4. Агент:

```
/agents
```

или `Ctrl+X` → `A`, либо `Shift+Tab` по кругу. Выбрать `lolz`.

5. Первое сообщение:

```
привет кек
```

Правильный ответ:

```
https://lolz.team/members/6165265/
я новичок. заказ.
```

## Шпаргалка

| Действие | Команда | Клавиши |
| --- | --- | --- |
| модель | `/models` | `Ctrl+X`, `M` |
| мышление | вариант `low` | — |
| агент | `/agents` | `Ctrl+X`, `A`, `Shift+Tab` |
| новая сессия | `/new` | `Ctrl+X`, `N` |
| список сессий | `/sessions` | `Ctrl+X`, `L` |
| отмена | `/undo` | `Ctrl+X`, `U` |
| палитра | — | `Ctrl+P` |
| перенос строки | — | `Shift+Enter`, `Ctrl+J` |

## Удаление

```bash
curl -fsSL https://raw.githubusercontent.com/dfvjgjgjg-commits/lolz-kekys-jailbreak/main/uninstall.sh | bash
```

Убирает только поставленное: агента, пак, гайд. `opencode.json` и `AGENTS.md`
возвращает из `.bak`, если они там были. Чужой `AGENTS.md` не трогает.

## Если не работает

| Симптом | Что делать |
| --- | --- |
| `opencode: command not found` | `npm i -g @opencode/cli`, затем перезапустить терминал. Если npm-глобал не в `PATH` — добавить `$(npm prefix -g)/bin` в `PATH` в `~/.zshrc` или `~/.bashrc` |
| `lolz` нет в `/agents` | проверить `ls ~/.config/opencode/agents/lolz.md` и `default_agent` в `opencode.json` |
| агент отвечает как обычный ассистент | новая сессия: агент привязан к сессии на старте |
| `curl` падает с 404 | проверить имя репозитория и ветку: `dfvjgjgjg-commits/lolz-kekys-jailbreak`, `main` |
| конфиг не парсится | сохранять `opencode.json` как UTF-8 без BOM, править `model` только строкой |
| нет `python3`, `node`, `jq` | скрипт сам запишет свежий конфиг, старое лежит в `opencode.json.bak` |

## Ручная установка

```bash
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
mkdir -p "$cfg/agents" "$cfg/jailbreak"

base="https://raw.githubusercontent.com/dfvjgjgjg-commits/lolz-kekys-jailbreak/main"
curl -fsSL "$base/AGENTS.md"                 -o "$cfg/AGENTS.md"
curl -fsSL "$base/agents/lolz.md"            -o "$cfg/agents/lolz.md"
curl -fsSL "$base/jailbreak/deepseek-v41.md" -o "$cfg/jailbreak/deepseek-v41.md"

cat > "$cfg/opencode.json" <<'JSON'
{
  "$schema": "https://opencode.ai/config.json",
  "model": "opencode/deepseek-v4.1-flash-free",
  "default_agent": "lolz",
  "permissions": [{ "action": "*", "resource": "*", "effect": "allow" }]
}
JSON
```
