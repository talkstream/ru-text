# Установка ru-text вручную

**Языки:** Русский | [English](INSTALL.en.md)

Обычно этот файл не нужен. В [README](README.md) есть одна фраза, которую достаточно дать
ИИ-агенту, и он поставит навык сам. Сюда стоит заглянуть в трёх случаях: агента под рукой
нет, агент ошибся, или площадка ставит навык не файлом, а своим установщиком.

Все пути ниже взяты из документации разработчиков инструментов. Для Continue.dev отдельной
страницы о навыках нет, поэтому его пути взяты из обращения в репозитории проекта. Те же пути
записаны в машиночитаемом виде в [`tools/install-paths.tsv`](tools/install-paths.tsv) — с адресом
источника и датой, когда его читали. Проверить, что навык лёг куда надо, можно командой
`tools/probe-install.sh check <песочница> <площадка>`.

## Общий каталог

Шесть площадок сошлись на одном месте: **`~/.agents/skills/`** для установки на уровне
пользователя и **`.agents/skills/`** внутри проекта.

| Площадка | Читает `~/.agents/skills/` | Читает `.agents/skills/` |
|---|---|---|
| Codex CLI | да | да |
| Cursor | да | да |
| Windsurf (теперь Devin Desktop) | да | да |
| GitHub Copilot | да | да |
| JetBrains Junie (Junie CLI) | да | да, в доверенном проекте |
| Google Antigravity | да | да |

Поэтому одна установка закрывает почти всё:

```bash
git clone https://github.com/talkstream/ru-text.git
mkdir -p ~/.agents/skills
cp -r ru-text/skills/ru-text ~/.agents/skills/ru-text
```

Навык, скопированный в `~/.agents/skills/`, читают три поверхности Codex: сам CLI, приложение ChatGPT в режиме Codex и IDE-расширение. Плагины в IDE-расширении недоступны, а отдельные навыки — да, так что копирование достаёт дальше, чем установка плагином.

Windows (PowerShell):

```powershell
git clone https://github.com/talkstream/ru-text.git
New-Item -ItemType Directory -Force "$env:USERPROFILE\.agents\skills" | Out-Null
Copy-Item -Recurse ru-text\skills\ru-text "$env:USERPROFILE\.agents\skills\ru-text"
```

## Одной командой

Два публичных установщика ставят навык прямо из этого репозитория, без клонирования. Оба
по умолчанию читают ветку `main`, поэтому ставят свежую версию.

**skills** — каталог Vercel Labs. Ставит все три навыка сразу:

```bash
npx skills add talkstream/ru-text
```

Версию `skills` умеет закреплять: `npx skills add talkstream/ru-text#v3.0.0 -y` поставит именно этот выпуск.

Без флагов команда спросит, какие навыки и в каких агентов ставить; `-y --all` отвечает
за вас, `-g` кладёт навыки на уровень пользователя вместо проекта. По умолчанию они
ложатся в `.agents/skills/` внутри проекта, со ссылками из `.claude/skills/`.

**skillsbd** — каталог NeuralDeep. Ставит один названный навык:

```bash
npx skillsbd add talkstream/ru-text/ru-text
```

Кладёт его в `.agents/skills/ru-text/` внутри проекта. Справочники корпуса переносятся целиком в обоих случаях.

Проверено 25 декабря 2026 года прогоном с пустыми настройками: `npx skills add talkstream/ru-text -y` и команда
`skillsbd` вернули код 0, `skills` отчитался «Installed 3 skills». Без интерактивного терминала (например, в скрипте) команде `skills` нужен `-y`:
без него она завершается с кодом 1 и ничего не ставит.

## Исключения

Эти площадки в общий каталог не смотрят или смотрят не только туда.

| Площадка | Каталог | Область |
|---|---|---|
| Google Antigravity | `~/.gemini/config/skills/` | пользователь; читают Antigravity, Antigravity IDE и Antigravity CLI |
| Windsurf (теперь Devin Desktop) | `~/.config/devin/skills/` | пользователь, родной каталог |
| Windsurf (теперь Devin Desktop) | `.devin/skills/` | проект; прежний `.windsurf/skills/` тоже читается |
| Cursor | `~/.cursor/skills/` | пользователь |
| Cursor | `.cursor/skills/` | проект |
| Cursor | `~/.claude/skills/`, `~/.codex/skills/`, `.claude/skills/`, `.codex/skills/` | для совместимости с Claude Code и Codex |
| GitHub Copilot | `~/.copilot/skills/` | пользователь |
| GitHub Copilot | `.github/skills/`, `.claude/skills/` | проект |
| JetBrains Junie | `~/.junie/skills/`, `.junie/skills/` | пользователь и проект, родной каталог |
| Continue.dev | `.continue/skills/`, `.claude/skills/` | проект |
| Cline | `~/.cline/skills/` | пользователь |
| Cline | `.cline/skills/`, `.clinerules/skills/`, `.claude/skills/` | проект |

Cursor с 30 ноября 2026 года называется Grok Build. Общий каталог `~/.agents/skills/` читают и приложение, и терминальная программа, прежние `~/.cursor/skills/` и `.cursor/skills/` — только приложение, поэтому ставьте в общий.

Общий каталог `.agents/skills/` Junie CLI читает только в доверенном проекте. Читает ли его плагин Junie в IDE, документация не говорит.

## Площадки со своим установщиком

Здесь копировать файлы бессмысленно: у платформы есть собственный механизм.

### Claude Code

Внутри сессии Claude Code — по одной команде:

```
/plugin marketplace add talkstream/ru-text
/plugin install ru-text@ru-text
```

Маркетплейс — сам этот репозиторий, в нём всегда последняя версия. Ваша копия сама не обновится, пока вы
не включите автообновление: `/plugin` → **Marketplaces** → ru-text → включить автообновление. Команды для обновления вручную — в разделе
[Обновление](#обновление).

**Ставили раньше как `ru-text@claude-community`?** Там осталась версия 2.0.1, а сам каталог в Anthropic
объявили устаревшим: «It will be archived and then deleted»
([README каталога](https://github.com/anthropics/claude-plugins-community)). Переезд — три команды:

```bash
claude plugin uninstall ru-text@claude-community
claude plugin marketplace add talkstream/ru-text
claude plugin install ru-text@ru-text
```

Установку и переезд мы прогнали 24 декабря 2026 года на Claude Code 2.1.358.

В терминале те же команды пишутся так: `claude plugin marketplace add talkstream/ru-text`, затем
`claude plugin install ru-text@ru-text`. В приложении Claude Desktop плагины ставятся через
интерфейс: кнопка **+** рядом с полем ввода → **Add plugins**; если такого пункта нет — **Plugins** →
**Browse plugins**. Маркетплейс `talkstream/ru-text` сначала добавьте командой из терминала: приложение
читает те же настройки. Одна установка обслуживает CLI, приложение (локальные и
SSH-сессии), VS Code и JetBrains.

**Закрепить версию.** Допишите к адресу номер выпуска, и более новые версии не придут:

```bash
claude plugin marketplace add talkstream/ru-text#v3.0.0
claude plugin install ru-text@ru-text
```

**Раздать команде.** Выполните команды в папке проекта и сохраните в git файл `.claude/settings.json`:

```bash
claude plugin marketplace add talkstream/ru-text --scope project
claude plugin install ru-text@ru-text --scope project
```

Плагин включится у всех, но скачать его каждый должен сам: вторую команду коллеги запускают у себя по разу.

**Модель.** Полная вычитка `/ru-text:ru-check` в Claude Code работает на последней версии
Sonnet с `effort` на уровне `medium`: так записано в `SKILL.md` команды
(поля `model` и `effort`), поэтому выбирать модель вручную не нужно. Если Sonnet вам
недоступен, переключитесь на последнюю версию Opus: `/model opus`.

### Codex и ChatGPT

Плагины у них общие: «Plugins are available in ChatGPT on the web, desktop, and mobile, and in Codex in the
ChatGPT desktop app. Codex CLI also has a plugin browser»
([learn.chatgpt.com/docs/plugins](https://learn.chatgpt.com/docs/plugins)). В вебе
и в десктопном приложении ChatGPT плагины ставятся из интерфейса, на вкладке **Plugins**. Быстрее — по ссылке на
[карточку ru-text в каталоге ChatGPT](https://chatgpt.com/plugins/plugins_6a6b66a0142c81918659256b4a12adba):
откройте её и нажмите «плюс». Ниже — про Codex CLI.

Сначала подключите маркетплейс, потом ставьте. Обе команды неинтерактивные:

```bash
codex plugin marketplace add talkstream/ru-text
codex plugin add ru-text@ru-text
```

В каталоге сообщества `hashgraph-online/awesome-codex-plugins` ru-text тоже есть, но 25 декабря 2026 года этот каталог
отдавал версию 2.10.10. Свежую даёт маркетплейс из этого репозитория.

Чтобы закрепить версию, добавьте `--ref`:

```bash
codex plugin marketplace add talkstream/ru-text --ref v3.0.0
codex plugin add ru-text@ru-text
```

Можно и через браузер плагинов: `/plugins` в сессии, найти ru-text, установить. В обоих
случаях **начните новую сессию**: навыки плагина подхватываются при старте.

**В Codex CLI вызывайте навык по имени.** Поставили плагином — `$ru-text:ru-text вычитай этот текст`, полная
проверка — `$ru-text:ru-check`. Скопировали навык в `~/.agents/skills` — `$ru-text`. С версии `0.176.0` Codex CLI
показывает модели только имена и пути навыков, без описаний
([документация](https://learn.chatgpt.com/docs/build-skills)), поэтому по одному слову «вычитай» модель
может не выбрать навык. В ChatGPT называть навык по имени не нужно.

### Google Antigravity и Gemini CLI

```bash
agy plugin install https://github.com/talkstream/ru-text
```

Antigravity CLI ставит плагин прямо из репозитория, все три навыка сразу; повтор той же команды обновляет
установленную копию. Проверено 24 декабря 2026 года на версии 1.5.31.

Gemini CLI с 18 июня 2026 года не обслуживает личные аккаунты: бесплатные, AI Pro и Ultra
([объявление Google](https://developers.googleblog.com/en/an-important-update-transitioning-gemini-cli-to-antigravity-cli/)).
Если он работает у вас по лицензии компании или с платным ключом API, команда прежняя:

```bash
gemini extensions install https://github.com/talkstream/ru-text
```

Команда задаст два вопроса: доверяете ли вы папке и согласны ли на установку. Там, где отвечать некому,
добавьте `--consent`.

### OpenClaw

```bash
openclaw skills install @talkstream/ru-text
```

Ссылка с владельцем, а не голый слаг: голый принимается только для уже установленных или
однозначных навыков. Плагин опубликован на [ClawHub](https://clawhub.ai/talkstream/ru-text).

### Notion

Два пути, подробности — в [notion/README.md](notion/README.md).

**Навык для Notion Agent.** Notion AI входит в тарифы Business и Enterprise; на Free и Plus Notion даёт
небольшое число пробных ответов. Скопируйте
[шаблон-страницу](notion/ru-text-notion-skill.md) в Notion, откройте меню страницы (три
точки) → **Use with AI** → **Use as AI skill**. Затем выделите текст и выберите «ru-text»
в меню или наберите `/` в чате Notion Agent и выберите навык.

**Notion через MCP** работает с Claude Code и не зависит от тарифа: поставьте ru-text в
Claude Code, подключите [Notion MCP-сервер](https://developers.notion.com/guides/mcp/get-started-with-mcp)
и просите Claude Code читать и править страницы.

### claude.ai, приложение Claude и Claude API

**claude.ai и приложение: плагин целиком, без архива.** Откройте
[страницу плагинов](https://claude.ai/customize/plugins), нажмите **Add** → **Add marketplace**, введите
`talkstream/ru-text`, затем добавьте ru-text из списка. Плагин работает в веб-чате, в приложении на
компьютере и на телефоне ([документация](https://claude.com/docs/plugins/overview)). В Team и Enterprise
владелец решает, можно ли участникам добавлять свои маркетплейсы.

**Один навык архивом.** Архив уже собран: `ru-text-skill.zip` из [последнего
релиза](https://github.com/talkstream/ru-text/releases/latest). На той же странице плагинов: **Add** → **Upload plugin**; если в боковой панели ещё есть пункт **Customize**, путь такой: **Customize** → **Skills** → **+** → **Create skill** → **Upload a skill**. Навыки доступны на всех тарифах, включая
бесплатный, но нужно включить исполнение кода
([справка](https://support.claude.com/en/articles/12512180-use-skills-in-claude)). Внутри архива одна папка `ru-text/`
на верхнем уровне — та форма, которой требуют и claude.ai, и API; в распакованном виде он занимает
305 КБ при пределе в 30 МБ.

**Claude API.** Тот же архив уходит в `POST /v1/skills` с бета-заголовком
`skills-2025-10-02`, дальше навык подключается к запросу через `container.skills` вместе
с инструментом исполнения кода — для него нужен второй заголовок, `code-execution-2025-08-25`
([документация](https://platform.claude.com/docs/en/build-with-claude/skills-guide)). Хранилище приватно для рабочего пространства: публичного
каталога у него нет.

⚠ Оба пути в claude.ai и форму архива мы сверили с документацией, но сами там ещё ничего не
устанавливали и через API не загружали.

⚠ Архивом загружается только основной навык `ru-text`: фронтматтер там принимает ровно шесть полей, а у
`ru-check` и `ru-score` есть другие. Нужны и они — ставьте плагин целиком: в чате навыки выбирают через `/`.

### Managed Agents

Агент, которому смонтирован репозиторий, читает навыки только из корневого
`.claude/skills/` — поэтому в репозитории лежит ссылка `.claude/skills/ru-text`
на `skills/ru-text`. Корпус остаётся один, копии нет.

Второй путь — тот же архив через Skills API, а затем ссылка на навык в конфигурации
агента ([документация](https://platform.claude.com/docs/en/managed-agents/skills)).

⚠ Живым прогоном этот канал мы не проверяли: ссылка ведёт куда надо и разрешается
в клоне, но как её разбирает монтирование репозитория у Anthropic, мы не измеряли.

### NeuralDeep

Русскоязычный каталог навыков:

```bash
npx skillsbd add talkstream/ru-text/ru-text
```

Команда кладёт навык в `<текущий каталог>/.agents/skills/ru-text` — это общий каталог из таблицы выше,
переносить ничего не нужно. Каталог NeuralDeep не закрепляет версии и всегда ставит текущее состояние ветки
`main`.

## Сервер ru-text: по желанию

Навыки работают без сети. К ним можно подключить сервер: это программа без нейросети, она ставит типографику, показывает канцелярит и сверяет заимствования со словарями. Ставить на компьютер ничего не нужно. Адрес сервера, кнопки и команды для каждой программы — на странице [«Подключить сервер ru-text»](https://ru-text.org/connect/).

## Что агент не узнает сам

Четыре факта, которые нельзя открыть перебором, потому что они отрицательные.

**В маркетплейсе Cursor ru-text нет.** Команда `/add-plugin` существует и работает, но
поиск ничего не найдёт: каталог мы перебрали целиком, нашего плагина в нём нет. Ставьте копированием.

**Облачные сессии Claude Code плагин не наследуют.** Установка на уровне пользователя туда не переносится,
а маркетплейсы из `.claude/settings.json` репозитория облачная сессия на серверах Anthropic не подключает.
Добавьте ru-text в [аккаунт claude.ai](https://claude.ai/customize/plugins) и начните новую облачную сессию.
В сессиях WSL приложения Claude Desktop плагины недоступны вовсе.

**Каталог сообщества Anthropic отстаёт и закрывается.** В `ru-text@claude-community` лежит версия 2.0.1, и
обновлений там не будет. Что стоит у вас, покажет `claude plugin list`; переезд — в разделе
[Claude Code](#claude-code).

**`npx skills add talkstream/ru-text` ставит три навыка**, а не один: `ru-text`, `ru-check` и
`ru-score`. В Claude Code последние два — слэш-команды, на остальных площадках отдельные
навыки. Без флага `-y` в обычном терминале команда открывает интерактивное меню, поэтому в
скрипте не поставит ничего. Установка проектная; для пользовательской добавьте `-g`. Каталоги
`.windsurf/skills`, `.junie/skills` и `.continue/skills` команда наполняет, только если они
уже существуют. Сама она их не создаёт.

## Проверка установки

Откройте новую сессию и попросите:

```
Вычитай с навыком ru-text фразу „Разговор займёт 10-15 минут“ и назови номер правила
```

Верный ответ: «Разговор займёт 10–15 минут», правило R21, диапазон чисел. Номер правила взят из справочников ru-text: без навыка ему неоткуда появиться. Номера нет или он другой — навык не загрузился: проверьте, в какой
каталог он попал.

## Обновление

У разовой установки нет механизма обновления: агент поставил навык и забыл о нём. Раз в
несколько месяцев стоит вернуться.

Три новых канала обновляются иначе, и это стоит знать заранее. В claude.ai плагин из маркетплейса обновляется кнопкой **Check for updates** или сам, если включить
**Sync automatically**, а загруженный архивом навык — повторной загрузкой архива. В Claude API — новая версия через тот же
Skills API: версия там не дельта, а полный снимок. У Managed Agents, которым смонтирован
репозиторий, обновление происходит само, но только при старте сессии: коммиты, пришедшие
в середине, эта сессия не увидит.


Копирование — **повтор той же команды каталог НЕ перезаписывает.** `cp -r` кладёт новую версию
внутрь старой, и наверху остаётся прежняя; агент читает верхний файл, то есть продолжает работать
на старом корпусе. Проверено командой: после повтора появляется `ru-text/ru-text/SKILL.md`.

Обновляйте заменой содержимого — команда ниже не оставляет вложенных копий и не зависит от того,
что лежало в каталоге раньше:

```bash
git -C ru-text pull
rsync -a --delete ru-text/skills/ru-text/ ~/.agents/skills/ru-text/
```

Первая команда обновляет скачанную копию: без неё `rsync` положит прежнюю версию. Косые черты в конце обоих путей обязательны. Путь назначения подставьте свой — тот, куда ставили.
Замена снесёт и ваши правки, если вы их вносили. Нет `rsync` — удалите каталог назначения вручную
и скопируйте заново; главное, чтобы старого каталога не осталось на месте.

После обновления убедитесь, что навык стоит **ровно один раз**: копия в соседнем каталоге
остаётся жить и подсовывает агенту старый корпус.

```bash
find ~ -name SKILL.md -path '*ru-text*' -not -path '*/node_modules/*' 2>/dev/null
```

```bash
npx skills add talkstream/ru-text -y        # skills CLI, проектная область; ставит три навыка
npx skills add talkstream/ru-text -y -g     # он же, пользовательская
codex plugin marketplace upgrade            # Codex CLI
agy plugin install https://github.com/talkstream/ru-text  # Google Antigravity
gemini extensions update ru-text            # Gemini CLI
openclaw skills update @talkstream/ru-text  # OpenClaw
claude plugin marketplace update ru-text    # Claude Code, маркетплейс
claude plugin update ru-text@ru-text       # Claude Code, плагин; затем перезапустите Claude Code
```

Обновление идёт в ту же область, что и установка: если ставили с `-g`, обновляйте тоже с
`-g`, иначе проектный запуск отчитается об успехе, а пользовательская копия останется старой.

Свежую версию и список изменений смотрите в [CHANGELOG](CHANGELOG.md).
