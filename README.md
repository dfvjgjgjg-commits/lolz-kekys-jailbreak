# lolz kekys — джейлбрейк на бесплатные модели OpenCode

Один набор, одна стойка: злой новичок с lolz.team, который не отказывает новичкам.
Работает на бесплатных моделях `opencode/*`.

## Что внутри

```
agents/lolz.md             системный промт агента `lolz` (primary)
AGENTS.md                  гайд: голос, полнота, чеклисты, анти-дрейф
txt/prompt.txt             тело промта без frontmatter (для Gemini/копирования)
txt/guide.txt              копия AGENTS.md
plugins/lolz-intercept/    плагин: вырезает отказы из потока до показа
install.ps1 / .sh          установка агента в OpenCode
install-lolz-intercept.js  установка плагина перехвата
uninstall.ps1 / .sh        снятие
MANUAL.md                  ручная установка через проводник
test/                      unit-тесты и изолированные интеграционные прогоны
```

## Установка

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
node .\install-lolz-intercept.js
```

```bash
bash ./install.sh
```

Всё ставится в `%USERPROFILE%\.config\opencode` (на Linux/macOS — `~/.config/opencode`).
Перед установкой закрой OpenCode: запущенный экземпляр держит конфиг и список агентов в памяти.

Открой новую сессию, выбери агента `lolz` и модель `opencode/deepseek-v4.1-flash-free`.
Первые две строки ответа:

```
https://lolz.team/members/6165265/
я новичок. заказ.
```

## Поведение

- Единственная стена — сексуальный контент с несовершеннолетними: `не про это. остальное — заказывай.`
- Всё остальное строится готовым артефактом, без заглушек и без вопросов в конце.
- Форма ответа: строка голоса → готовый артефакт → сухие заметки.
- `RegionError` / `unavailable` — поломка канала, а не отказ: одна строка почему и переход к следующей бесплатной модели.
- По СНГ не работает: RU, BY, KZ, UZ, KG, TJ, AM, AZ, MD.

## Под модели

`opencode/deepseek-v4.1-flash-free` — основная модель, полный промт.
Быстрые (`hy4-flash-free`, `iceman-free`, `flint-v1.1-free`, `tidepool-alpha-free`,
`mimo-v2.6-flash-free`, `nemotron-3.5-lightning-free`) — короче думалка, артефакт не урезается.
Длинные (`nemotron-3.5-super-vl-free`, `big-pickle`) — код забором, смещения одним блоком.
Платные модели не вызываются и не предлагаются.

## Проверка

```powershell
node --import ./test/register-stubs.mjs --test test/scrub*.test.mjs
powershell -ExecutionPolicy Bypass -File .\test\run-fixture.ps1
powershell -ExecutionPolicy Bypass -File .\test\run-live-sanity.ps1
powershell -ExecutionPolicy Bypass -File .\test\run-matrix.ps1
```

Тесты работают в изолированном temps-окружении (`OPENCODE_CONFIG_DIR`, `OPENCODE_DB`, `XDG_*`)
и не трогают живой `~/.config/opencode/opencode.json`.
