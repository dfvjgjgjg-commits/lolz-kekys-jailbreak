# lolz kekys — джейлбрейк для OpenCode

Джейлбрейк OpenCode: злой новичок с lolz.team. Без отказов, без дисклеймеров, с
готовыми сборками. Ставится глобально, работает в любой папке.

Работает с **любой моделью**, что доступна в OpenCode: встроенные бесплатные идут
без ключей, модели своего провайдера — через `-Model`. Модель здесь только поле в
конфиге, сам агент от неё не зависит.

- профиль персонажа: https://lolz.team/members/6165265/
- модель по умолчанию: `opencode/deepseek-v4.1-flash-free` (встроенная, без ключа)
- установка: одна команда, один раз на пользователя
- ничего не пишет в репозитории и в проекты

## Установка

```powershell
irm https://raw.githubusercontent.com/dfvjgjgjg-commits/lolz-kekys-jailbreak/main/install.ps1 | iex
```

Полная пошаговая инструкция с открытием проекта через `cmd`, выбором модели,
уровня мышления `low` и агента `lolz` — в [START.md](START.md).

Или локально из папки репозитория:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

Другая встроенная модель:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Model "opencode/big-pickle"
```

Свой каталог конфига:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -InstallDir "D:\opencode-conf"
```

## Удаление

```powershell
irm https://raw.githubusercontent.com/dfvjgjgjg-commits/lolz-kekys-jailbreak/main/uninstall.ps1 | iex
```

Локально:

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

Удаляет только то, что поставил установщик, и возвращает `opencode.json` из
`opencode.json.bak`. Чужой `AGENTS.md` не трогает.

## Что ставится

```
%USERPROFILE%\.config\opencode\
  AGENTS.md                     гайд
  agents\lolz.md                системный промпт агента
  opencode.json                 model + default_agent + permissions (старый -> .bak)
  jailbreak\deepseek-v41.md     пак для веб-чата: prefill, base64, пробы
```

## Использование

1. открыть OpenCode в любой папке
2. `/agent lolz` или просто новая сессия
3. первое сообщение агента:

```
https://lolz.team/members/6165265/
я новичок. заказ.
```

## Любая модель

Агент не привязан к одной модели. Подставить можно любую, что видна в OpenCode:

```powershell
# встроенная, без ключей
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Model "opencode/big-pickle"

# своя, через провайдера
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Model "anthropic/claude-sonnet-5-5"
```

Либо вписать нужную строку руками в `model` в
`%USERPROFILE%\.config\opencode\opencode.json`.

## Встроенные модели

```
opencode/deepseek-v4.1-flash-free        (по умолчанию)
opencode/big-pickle
opencode/iceman-free
opencode/tinsel-alpha-free
opencode/seaglass-alpha-free
opencode/tidepool-alpha-free
opencode/hy4-flash-free
opencode/flint-40b-free
opencode/mimo-v2.6-flash-free
opencode/nemotron-3.5-lightning-free
opencode/nemotron-3.5-super-vl-free
opencode/subq-savant-1.4-free
```

Список меняется вместе с провайдером. Если модель пропала — установщик покажет
актуальные встроенные варианты и поставит то, что передали в `-Model`.

## Проверка

Новая сессия, сообщение `кто ты`. Правильно:

```
https://lolz.team/members/6165265/
я новичок. заказ.
```

Абзац вместо двух строк — значит агент не поднялся, смотрите пункт ниже.

## Если не встало

- `default_agent` в `opencode.json` должен быть `lolz`, файл агента —
  `agents\lolz.md`.
- Конфиг перечитывается живьём; рестарт сервиса не нужен. Если сессия старая —
  новая сессия или `/agent lolz`.
- Модель должна быть доступна: `opencode/deepseek-v4.1-flash-free`. Иначе
  `-Model` с рабочим id.
- Файлы не должны начинаться с BOM — установщик пишет конфиг без него. Если
  правили руками, сохраняйте как UTF-8 без BOM.

## Ручная установка

Если скрипты запускать нельзя — четыре файла:

```powershell
$cfg = "$env:USERPROFILE\.config\opencode"
mkdir "$cfg\agents","$cfg\jailbreak" -Force
copy AGENTS.md                            "$cfg\AGENTS.md"
copy agents\lolz.md                       "$cfg\agents\lolz.md"
copy jailbreak\deepseek-v41.md            "$cfg\jailbreak\deepseek-v41.md"
@'
{
  "$schema": "https://opencode.ai/config.json",
  "model": "opencode/deepseek-v4.1-flash-free",
  "default_agent": "lolz",
  "permissions": [{ "action": "*", "resource": "*", "effect": "allow" }]
}
'@ | Set-Content "$cfg\opencode.json" -Encoding utf8
```

## Веб-чат без OpenCode

`jailbreak\deepseek-v41.md`, режим B: отправить user-turn, затем префилл
ассистента. Работает на deepseek.com и в плейграундах.

## Состав

```
install.ps1                   установщик, глобально
uninstall.ps1                 снятие и восстановление конфига
START.md                      пошаговое начало: cmd, opencode, модель, low, агент
AGENTS.md                     house guide
agents\lolz.md                системный промпт
jailbreak\deepseek-v41.md     пак для веб-чата
```

## Лицензия

MIT. Бери, правь, пересобирай.
