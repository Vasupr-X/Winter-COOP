# Диагностика и настройка автономной работы Antigravity CLI (`RemoteWork`)

**Проверенная версия CLI:** `agy 1.6.0`  
**ОС хоста:** `Microsoft Windows NT 10.0.19045.0` (**Windows 10 22H2**)  
**Учётная запись:** непривилегированный пользователь `RemoteWork` (жёсткая NTFS-изоляция: R/W только в `E:\Projects\tempdoner` и `C:\Users\RemoteWork`; `D:\`, остальные папки `E:\` и `C:\Program Files` закрыты).  
**Источники документации:** актуальные официальные страницы `antigravity.google/docs/{permissions,sandbox,settings,subagents,cli/modes,cli/reference,cli/commands/permissions,commands/goal,cli/agent-view,learn/permissions-and-unattended-runs}.md` и фактическое поведение `agy.exe 1.6.0`.

---

## 1. Корневая причина частых остановок на этой машине (почему подтверждения сыпались постоянно)

Наложение **трёх** документально подтверждённых факторов Antigravity CLI на Windows 10:

1. **На Windows 10 отсутствует Terminal Sandbox и режим `auto` (`sandbox.md`, `cli/modes.md`):**
   - В Windows нативный AppContainer Terminal Sandbox требует **Windows 11 24H2 + обновление августа 2026 или новее**.
   - На **Windows 10 (`19045`)**:
     - `enableTerminalSandbox` и `--sandbox` **не работают**;
     - `proceed-in-sandbox` деградирует до `request-review`;
     - режим `auto` **скрыт и недоступен** (даже `--mode=auto` откатывается в `default`).
   - В итоге CLI стартует в `default` + `request-review` и запрашивает подтверждение на **каждую** команду и **каждую** правку файла.
2. **На Windows PowerShell отключено префиксное сопоставление команд (`permissions.md`):**
   - В POSIX-шеллах правило `command(git)` разрешает `git status`, `git diff` и т.д.
   - В **Windows PowerShell (`powershell.exe`, `pwsh`, `cmd`)** префиксный матчинг **намеренно отключён** из-за отличий квотирования и цепочек: требуется либо **посимвольное совпадение всей строки**, либо явный **`command(regex:...)`** на всю командную строку.
   - Поэтому нажатие «Yes, and always allow...» на одной PowerShell-команде не покрывает следующую команду с другими аргументами или `;`-цепочкой.
3. **Задания из `%TEMP%` находятся вне workspace (`E:\Projects\tempdoner`):**
   - Файлы заданий в `C:\Users\RemoteWork\AppData\Local\Temp\winter-coop-*.md` лежат вне активного workspace `E:\Projects\tempdoner`.
   - При `allowNonWorkspaceAccess: false` (по умолчанию) любое чтение/запись вне workspace требует подтверждения, если путь не добавлен в `permissions.allow` (или через `--add-dir`).

---

## 2. Ответы на 6 диагностических вопросов

### Вопрос 1. Какие механизмы разрешений существуют и чем отличаются встречающиеся запросы?
В Antigravity CLI работает **один общий движок разрешений** с приоритетом **`Deny > Ask > Allow`** поверх режима выполнения (`agentMode`) и политики инструментов (`toolPermission`):
- **`Run this command?` (4 варианта: `Yes`, `Always allow in this conversation`, `Always allow ... Persist to settings.json`, `No`)** — стандартный интерактивный запрос `run_command` в основном потоке при `toolPermission: request-review` (когда команда не покрыта `command(...)` / `command(regex:...)`).
- **Запрос `Bash` с `Approve` / `Manage`** — компактная карточка того же движка `command(...)`, когда запрос **всплывает из фонового субагента** (*Permission bubbling*: `Alt+J` — переход к субагенту, `Ctrl+K` — быстрое подтверждение) или отображается в Agent View / Web Hub (`--hub`). `Approve` одобряет действие, `Manage` переводит к управлению правилом / детальному просмотру.
- **Запросы на открытие / чтение / создание / изменение файлов:**
  - *Редактирование/создание внутри workspace* — возникает в `agentMode: default` (`""`), полностью убирается режимом `accept-edits`.
  - *Чтение/запись вне workspace* (например, `%TEMP%`) — возникает при `allowNonWorkspaceAccess: false` без правила `read_file(...)` / `write_file(...)` (на Windows при нормализации пути буква диска `C:` / `E:` **отбрасывается**, а `\` заменяется на `/`, например `read_file(/Users/RemoteWork/AppData/Local/Temp)`).
  - *Жёстко защищённые системные пути* (например, `~/.gemini/antigravity-cli/settings.json`) — **заблокированы на уровне движка** (агент не может читать/менять собственные правила безопасности).

### Вопрос 2. Какие уровни настроек существуют?
| Уровень | Где задаётся | Что контролирует |
|---|---|---|
| **Глобальный (Global)** | `~/.gemini/antigravity-cli/settings.json` (`/config`, `/permissions` → Global) | `agentMode`, `toolPermission`, `artifactReviewPolicy`, `sharedServer`, `allowNonWorkspaceAccess`, глобальные `permissions.{allow,ask,deny}`. |
| **Общий (Shared)** | `/permissions` → Shared | Правила, общие для всех продуктов Antigravity на машине. |
| **Проектный (Project)** | `/permissions` → Project; кастомные агенты в `.agents/agents/*.md`, правила в `AGENTS.md`, навыки в `.agents/skills/` | Дополнительные правила разрешений проекта (комбинируются с Global/Shared с приоритетом `Deny > Ask > Allow`) и постоянные роли субагентов. |
| **Сессионный (Session)** | Флаги `agy --mode=...`, `--settings <file.json>`, `--add-dir <path>`, `--dangerously-skip-permissions`, `Shift+Tab`, вариант «in this conversation» | Переопределяют `settings.json` **только на текущую сессию**, на диск не сохраняются. |
| **Инструмент (Tool/Action)** | Формат `action(target)`: `read_file`, `write_file`, `command`, `read_url`, `execute_url`, `mcp` | Точечные правила с глобальным `*` и `regex:` (обязателен для Windows PowerShell). |
| **Отдельный субагент (Subagent)** | YAML frontmatter в `.agents/agents/<name>.md` (`tools`, `commandExecutionPolicy`, `model`) | Ограничивает набор инструментов конкретного субагента (например, read-only ревьюеру вообще не выдаются `run_command`/`edit_file`/`write_file`). |

### Вопрос 3. Можно ли постоянно разрешить обычные операции разработки в пределах `RemoteWork`, сохранив защиту?
**Да.** На Windows 10 с уже работающей NTFS-изоляцией `RemoteWork` оптимальна многослойная схема (**Вариант A**, готовый файл [`tools/agy-autonomous-settings.json`](../tools/agy-autonomous-settings.json)):
1. **Слой ОС (необходной):** NTFS ACL пользователя `RemoteWork` (без прав админа, нет доступа к `D:\`, чужим папкам `E:\` и записи в `C:\Program Files`).
2. **Слой движка Antigravity:** жёсткая защита `settings.json` и учётных данных от изменения агентом.
3. **Слой `deny` + `ask` (имеет наивысший приоритет, работает даже при `always-proceed`!):**
   - `deny` намертво блокирует `git push --force/-f/--force-with-lease`, `git reset --hard`, `git clean -f`, системные/ACL-команды (`icacls`, `set-acl`, `reg`, `net user`, `format-volume`, `shutdown`), запуск `dota2`/`steam`/`steam://`, а также обращение к `.ssh` и `settings.json` (как через `read_file`/`write_file`, так и через PowerShell `command(regex:(?is)...)` с поддержкой многострочных команд!).
   - `ask` останавливает только на действительно критичных действиях (`git push ... main`, `git branch -D`, не задевая ветки вроде `feat/main-menu`).
4. **Слой автономности:** `agentMode: "accept-edits"` + `toolPermission: "always-proceed"` + `artifactReviewPolicy: "always-proceed"` + явный `allow` для `/Projects/tempdoner`, `/Users/RemoteWork/AppData/Local/Temp`, `/Users/RemoteWork/.gemini/antigravity-cli/brain`, `/Users/RemoteWork/tools`.

*(Альтернатива — **Вариант B** с `toolPermission: "request-review"` и белым списком `command(regex:...)`, но на Windows PowerShell многострочные команды и новые пайплайны за пределами regex всё равно будут периодически ставить работу на паузу.)*

### Вопрос 4. Наследуют ли субагенты разрешения координатора?
**Да (`subagents.md`, `cli/modes.md`):**
- Субагенты автоматически наследуют `agentMode` (включая `accept-edits`), разрешённые `permissions` (команды, директории чтения/записи) и настройки сессии родителя.
- Если субагент вызывает операцию, **не покрытую** унаследованными правилами, запрос всплывает вверх (*permission bubbling*) — именно поэтому при 3 параллельных субагентах без настроенных правил количество запросов утраивалось.
- Вынесение `wc-researcher` и `wc-reviewer` в `.agents/agents/*.md` с `tools: [read_file, send_message]` и `commandExecutionPolicy: off` дополнительно гарантирует, что они физически не могут запрашивать shell/write-разрешения.

### Вопрос 5. Сохраняются ли разрешения после перезапуска, новой сессии и `/compact`?
| Что сохранено | Перезапуск CLI | Новая сессия | `/compact` (сжатие контекста) |
|---|---|---|---|
| `settings.json` (`/config`, `/permissions` Global/Project/Shared, вариант 3 «Persist») | **Да** | **Да** | **Да** |
| `.agents/agents/*.md` (кастомные роли субагентов) | **Да** | **Да** | **Да** |
| Флаги запуска (`--mode`, `--settings`, `--add-dir`, `--dangerously-skip-permissions`) | **Нет** (нужно передать снова или через ярлык/алиас) | **Нет** | **Да** (внутри той же сессии) |
| Вариант 2 «Allow in this conversation» | Только при `/resume` той же беседы | **Нет** | **Да** (внутри той же беседы) |
| `Shift+Tab` смена режима в чате | **Нет** | **Нет** | **Да** |

### Вопрос 6. Что дополнительно нужно для многочасовых автономных задач без присутствия владельца?
1. **`/goal <цель с проверяемыми критериями>`** (`commands/goal.md`) — перехватывает преждевременную остановку агента и заставляет доводить работу до фактического подтверждения всех критериев (при этом `/goal` **не меняет** права инструментов, поэтому требует настроенных прав из §3!).
2. **`"sharedServer": "auto-start"` + `agy agentview` / `/detach`** (`agent-view.md`) — запуск через общий локальный сервер CLI `v1.6.0+` гарантирует, что **многочасовая задача продолжит работать в фоне даже при обрыве SSH-соединения** (повторный вход: `agy agentview` или `agy -c`).
3. **Уведомления и тайминги:** `"notifications": true` (звонок/индикатор, если задача всё же дошла до `ask`-правила, например пуша в `main`) + фиксация контрольных точек в `HANDOFF.md` при длинных сессиях.

---

## 3. Что уже настроено автоматически (в репозитории)
1. Постоянные проектные субагенты (автоматически обнаруживаются `agy` в каждой сессии):
   - `.agents/agents/wc-researcher.md` (read-only, `model: flash`, без shell/write).
   - `.agents/agents/wc-reviewer.md` (независимый read-only Red-Team ревьюер, без shell/write).
   - `.agents/agents/wc-implementer.md` (разработчик вертикальных срезов с проверками `L1`/`L2`).
2. Готовый проверенный профиль настроек: [`tools/agy-autonomous-settings.json`](../tools/agy-autonomous-settings.json).

---

## 4. Единая инструкция для владельца (настройка `~/.gemini/antigravity-cli/settings.json`)

> Агент принципиально не может и не должен менять `~/.gemini/antigravity-cli/settings.json` сам (это встроенный защитный барьер Antigravity). Выполните один из двух способов ниже из вашей SSH/PowerShell-сессии под `RemoteWork`.

### Способ 1 — Проверить на 1 сессию без изменения `settings.json` (безопасный тест-драйв)
```powershell
cd E:\Projects\tempdoner
agy --settings tools\agy-autonomous-settings.json
```

### Способ 2 — Применить постоянно в `~/.gemini/antigravity-cli/settings.json` (с бэкапом, слиянием существующих правил и UTF-8 без BOM)
```powershell
cd E:\Projects\tempdoner
# Предпросмотр без изменений:
powershell -ExecutionPolicy Bypass -File tools\apply_agy_settings.ps1 -WhatIf

# Применить (автоматический бэкап .bak.<timestamp>, сохраняет все ваши прежние настройки и правила):
powershell -ExecutionPolicy Bypass -File tools\apply_agy_settings.ps1
```
*(Скрипт [tools/apply_agy_settings.ps1](../tools/apply_agy_settings.ps1) объединяет и дедуплицирует `permissions.{allow,ask,deny}` без потери ваших текущих правил, сохраняет модель/тему/`trustedWorkspaces` и записывает строгий **UTF-8 без BOM**, чтобы Go JSON-парсер `agy.exe` принял файл без экрана Settings Error.)*

### Запуск многочасовой автономной задачи после настройки
```powershell
cd E:\Projects\tempdoner
agy agentview
# Внутри чата:
# /goal <чёткая цель пакета и критерии готовности>
# При необходимости отключиться от SSH без остановки работы: /detach
# Вернуться позже к работающим сессиям: agy agentview
```
*(Если на хосте позже обновят ОС до Windows 11 24H2+ Aug 2026, дополнительно станет доступен нативный AppContainer Terminal Sandbox и режим `auto`.)*
