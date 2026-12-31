---
name: sprava-ide
description: Interact with Sprava IDE from Claude Code terminals — open files, manage tabs, set the current task's status via setTaskStatus(), read the current task's data via getTaskData(), find or list the project's tasks via getTaskList(), get the current task's recommended next subtask via getNextTask(), launch another task's terminal via launchTask(), show a toast notification via notify(), add a file to the terminal's file panel via addSessionFile() (a session without a task must add each file of its work, because its panel lists nothing by itself), coordinate a piece of work as a graph of tasks, subtasks and sessions shown above the terminal and start each in a session of its own, and add/remove/clear context-panel buttons via the addButton()/addStickyButton()/addLaunchButton()/addStickyLaunchButton()/removeButton()/clearButtons() syntax. Use when SPRAVA_PORT env var is present.
---

# Sprava IDE Actions

Control the Sprava IDE from Claude Code terminals via API endpoints.

All actions run scripts shipped inside this plugin, invoked as `"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/<name>.sh"` — `${CLAUDE_PLUGIN_ROOT}` is substituted by Claude Code with the plugin's installation directory.

Every action prints the IDE's answer on stdout and exits 0 only when the IDE did what it was asked. When the IDE refuses the call (HTTP ≥ 400) or cannot be reached, the script prints the IDE's error body and the reason on stderr and exits 1 — read the reason and tell the user; never report the action as done.

## When to Use

- When you want to show a file to the user in the IDE's file viewer
- **When you see `addButton(...)`, `addStickyButton(...)`, `addLaunchButton(...)`, `addStickyLaunchButton(...)`, `removeButton(...)`, or `clearButtons()` in user input — handle it via the "Context Panel Buttons" section below.**
- Only available in terminals spawned by Sprava IDE (SPRAVA_* env vars present)

## Open File

Open a file in the IDE's built-in file viewer (new tab):

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/open-file.sh" /absolute/path/to/file.ts
```

Open a file alongside the current terminal (split view):

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/open-file.sh" --split /absolute/path/to/file.ts
```

Optional: include line number to highlight a specific line:

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/open-file.sh" /absolute/path/to/file.ts 42
```

## Session Files

Every Sprava terminal has its own file panel and a git-ignored drafts directory in the project, `$SPRAVA_SESSION_DIR`. The files you add stay listed after a page reload, an IDE restart, or a resume of this conversation, and only this terminal lists them.

- **In a session without a task** (`$SPRAVA_TASK_ID` empty), nothing is listed unless you add it: there is no feature directory for the panel to read. **Add each file of the work yourself, as soon as it exists**, without being asked: what you write for the developer (a plan, notes, a report, a draft) and an existing document the work is about. Don't add every source file you read or edit, only one the developer has to look at. Before you end your turn, check that nothing is missing.
- **In a task terminal** (`$SPRAVA_TASK_ID` set), files that belong to the task go into its feature directory, where the panel lists them without being added. Add a file only when the developer should read it but it does not belong to the task: a summary, a review draft, notes.
- **Write drafts into `$SPRAVA_SESSION_DIR`**, not your scratchpad, when they are meant for the developer. The IDE can't read files outside the project and the home directory, so a draft in `/tmp` can't be shown.
- **Add a file to the panel** — `addSessionFile(<path>)` — when the developer should be able to find it again. Opening, reading or writing a file never adds it.

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/add-session-file.sh" "$SPRAVA_SESSION_DIR/plan.md"
```

The path must be absolute and the file must exist. Adding it twice is harmless. To also show it now, open it with `open-file.sh`.

Errors: the script prints the IDE's error body on stderr and exits 1 on HTTP ≥ 400 — a **400** means a relative, missing or unreadable path.

## Get View State

Query the current IDE layout state (mode, panel count, active panel):

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/get-viewstate.sh"
```

Returns JSON with:
- `layoutMode` — effective mode (`normal`, `focus`, or `switcher`); `auto` is resolved before reporting
- `layout` — layout type (e.g., `two-column`, `three-column`)
- `paneCount` — number of visible panels (1–8)
- `activePanel` — index of the active/focused panel

## Update Terminal Tab Label

Rename the current terminal tab:

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/update-terminal-label.sh" "New Label"
```

Updates the tab visible in the IDE's tab bar. The target is always the current terminal (derived from `$SPRAVA_TERMINAL_ID`).

## Set Terminal Tab Completed State

Mark the current terminal tab as completed (work is done):

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/set-terminal-completed.sh"
```

Clear the completed flag:

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/set-terminal-completed.sh" false
```

The tab turns solid green to signal completion. The target is always the current terminal (`$SPRAVA_TERMINAL_ID`).

## Close Terminal Tab

Close the current terminal tab:

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/close-terminal.sh"
```

Removes the tab from the IDE and terminates its PTY process. The target is always the current terminal (`$SPRAVA_TERMINAL_ID`). The user-facing close-confirmation dialog is bypassed when closing via the API.

## Set Task Status

Set the status of the current task — `setTaskStatus(<status>)`:

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/set-task-status.sh" in-progress
```

The target is always the current task (the issue, derived from `$SPRAVA_TASK_ID`); a `:subtask` suffix is ignored because status is task-level (e.g. `DEV-1942:1` updates `DEV-1942`).

Allowed values are the project's task statuses. The built-in default set is:

- `new`, `preparation`, `in-progress`, `testing`, `released`, `closed`

A project whose tasks are controlled by a task-management plugin (e.g. an external tracker) defines its own status set instead. An unknown value returns a `400` with a clear error.

## Get Task Data

Fetch the current task's data — `getTaskData()`:

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/get-task-data.sh"
```

The target is always the current task (the issue, derived from `$SPRAVA_TASK_ID`); a `:subtask` suffix is ignored because the data is task-level. Prints the task JSON:

- `id`, `title` — task identifier and title
- `metadata.status` — current status (plus `notes`, `tags`, optional `link`)
- `description` — content of the task's `description.md`, or `null` when the file is absent
- `subtasks[]` — the checklist: each subtask has `id`, `title`, `checkboxes[]` (`{ checked, text }`), nested `children[]`, and associated `files[]`
- `progress` — `{ total, completed, percentage }` across all checklist items
- `files[]` — task-level files (name, path, type)

Example — read the current task's status and remaining checklist:

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/get-task-data.sh" | jq '{status: .metadata.status, description, todo: [.subtasks[] | {id, title, open: [.checkboxes[] | select(.checked | not) | .text]}]}'
```

Errors: when `SPRAVA_PORT`, `SPRAVA_PROJECT_ID`, or `SPRAVA_TASK_ID` is unset the script prints a clear message to stderr and exits 1. An unknown task id prints the IDE's 404 body (`{"error": "Task <id> not found"}`) on stderr and exits 1; any HTTP error ≥ 400 exits non-zero the same way.

## Get Task List

Find or list the project's tasks — `getTaskList(<search>?, <statuses>?, <limit>?)`:

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/get-task-list.sh" [search] [statuses] [limit]
```

All arguments are optional (pass `""` to skip an earlier positional):

- `search` — case-insensitive substring match over task id and title (the same filter as the IDE task list's search box)
- `statuses` — comma-separated status filter, e.g. `new,in-progress`
- `limit` — maximum tasks returned, default **10** (the primary use case is finding a specific task, not dumping the full list)

Prints `{ data: [...], total }` where each entry is a per-task summary (no checklists or file bodies):

- `id`, `title` — task identifier and title
- `status` — current status, or `null` when unset
- `progress` — `{ total, completed, percentage }` across the task's checklist items

`total` always reports the overall match count, so more matches than `limit` are visible — refine the search or raise the limit.

Examples — find a task by name fragment; list everything in progress; full listing:

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/get-task-list.sh" "auth"
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/get-task-list.sh" "" in-progress
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/get-task-list.sh" "" "" 1000
```

Errors: when `SPRAVA_PORT` or `SPRAVA_PROJECT_ID` is unset the script prints a clear message to stderr and exits 1. An unknown project prints the IDE's 404 body (`{"error": "Project not found"}`) on stderr and exits 1; any HTTP error ≥ 400 exits non-zero the same way.

## Get Next Task

Get the current task's recommended next subtask — `getNextTask()`:

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/get-next-task.sh"
```

The target is always the current task (the issue, derived from `$SPRAVA_TASK_ID`; a `:subtask` suffix is stripped). The IDE recommends the first root subtask, in `to-do.md` document order, that is **not completed and not started** (zero checked boxes, including nested children) and has **no live terminal session** for that subtask. Partially-checked subtasks (work in flight) and subtasks another open terminal was launched for are skipped. Prints the recommended subtask **in full** — the same `Subtask` shape as `getTaskData`'s `subtasks[]`: `id`, `title`, `level`, `checkboxes[]`, nested `children[]`, associated `files[]`, and `effectiveAssignee` (`{ id, source }`, present only when the subtask has a resolved assignee):

```json
{
  "next": {
    "id": "P-2",
    "title": "Open Website URL",
    "level": 1,
    "checkboxes": [{ "checked": false, "text": "Navigate to the URL" }],
    "children": [],
    "files": [],
    "effectiveAssignee": { "id": "d.karviga", "source": "explicit" }
  }
}
```

When nothing qualifies — every subtask is completed, started, or has a live session — the result is an explicit empty recommendation, not an error (exit 0):

```json
{ "next": null }
```

Example — pick up the next subtask, or report there is nothing to do:

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/get-next-task.sh" | jq -r 'if .next then "next: \(.next.id) — \(.next.title)" else "nothing to pick up" end'
```

Errors: when `SPRAVA_PORT`, `SPRAVA_PROJECT_ID`, or `SPRAVA_TASK_ID` is unset the script prints a clear message to stderr and exits 1. An unknown task id prints the IDE's 404 body (`{"error": "Task <id> not found"}`) on stderr and exits 1; any HTTP error ≥ 400 exits non-zero the same way.

## Notify

Show a toast notification in the IDE — `notify(<message>, <level>)`:

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/notify.sh" "Build finished" success
```

Use this to signal *needs attention* (build done, blocked on input) — distinct from the solid-green completed tab, which only says *done*. The toast appears in the IDE; its secondary line carries the originating terminal's task title and tab label, so the developer sees which session is talking.

`level` is optional and defaults to `info`. Allowed values:

- `info`, `success` — auto-dismiss after a few seconds
- `warning`, `error` — persist until the developer dismisses them

The target terminal is always the current one (`$SPRAVA_TERMINAL_ID`). An unknown level returns a `400` with a clear error.

## Launch Task

Open a terminal for another task — `launchTask(<taskId>, <subtaskId>?, <input>?)`:

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/launch-task.sh" TASK-2 P-1
```

Launches a terminal for `<taskId>` (and optional `<subtaskId>`) using the project's **default** run configuration for that scope — the same one the tasks-list play button fires. Pass a free-form `<input>` to run that command/prompt instead of the default config's command (the spawn type — claude vs shell — still follows the default config; with no config at all, `<input>` runs in a new claude terminal). Pass `""` for the subtask slot to skip it. Use this to chain work — e.g. when one subtask finishes, start the next without the developer clicking a button.

When the calling terminal is completed/idle the launch **reuses its pane**; otherwise it opens a new tab — mirroring the launch button. Pane reuse targets the calling terminal via `$SPRAVA_TERMINAL_ID` (present in IDE claude terminals).

From a **coordinator**, or from a terminal one started, the launch joins the coordinator's graph instead: it opens inside the coordinator's tab, adds the task or subtask to the graph when it is missing, and leaves the calling terminal open. It is refused, with the reason and exit 1, while a session is at work on that task or subtask there. See [coordinating.md](coordinating.md).

When the default run configuration has a **Required Form** and no `<input>` is given, the IDE opens that form in the IDE Window first and waits for the developer. The terminal with the returned `terminalId` opens only once they submit it — with the form's values appended to the command — and never if they cancel. The call itself still returns at once, so do not assume the terminal is running yet. A free-form `<input>` replaces the configuration's command, so it runs without the form.

Prints the launched terminal's id and tab label:

```json
{ "terminalId": "0f9c8e2a-…", "tabLabel": "TASK-2:P-1" }
```

Examples — start a subtask with the default config; start a task with a free-form prompt:

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/launch-task.sh" DEV-1942 7
"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/launch-task.sh" DEV-1942 7 "/sprava:proceed-to-implementation DEV-1942:7"
```

Errors: when `SPRAVA_PORT` or `SPRAVA_PROJECT_ID` is unset, or `<taskId>` is missing, the script prints a clear message to stderr and exits 1. An unknown task id prints the IDE's 404 body (`{"error": "Task <id> not found"}`) on stderr and exits 1; any HTTP error ≥ 400 exits non-zero the same way. The launch is best-effort — it needs a connected IDE that owns the calling terminal; when none is connected, no terminal opens.

## Coordinate Work

Show the work this session coordinates as a graph above its terminal: tasks, subtasks and named sessions, what waits for what, and what is done, blocked or ready. Use it when the developer asks you to coordinate, orchestrate or keep an overview of several pieces of work, or to build a graph of them, and to start several of them side by side. The session is told when something under it waits, is done, failed or was closed, and reads how everything stands with `get-graph.sh`. It passes messages and answers on with `send-to-node.sh`.

Read [coordinating.md](coordinating.md) first: it has every action, an example for each case, and what each refusal means.

## Context Panel Buttons

Show clickable buttons in the IDE's context-action row at the bottom of the current pane. Clicking a button types the configured command into THIS terminal and submits it. Buttons are scoped to the current terminal (`$SPRAVA_TERMINAL_ID`).

These are runtime context-panel buttons — pure HTTP calls into the IDE. They do NOT create files, do NOT read frontmatter, and do NOT need a matching command file. (Sidebar-row buttons declared in `.claude/commands/*.md` frontmatter are a separate mechanism handled by the run-configuration system, not by this skill.)

### Syntax — fire-and-forget

When the user (or you) write any of the following, **immediately** run the matching Bash script. Do not create any files. Do not validate. Do not check whether the command exists. Do not read frontmatter or any other files. Do not explain. Do not enter any other skill. Just run the script.

| Syntax | Action |
|---|---|
| `addButton("<id>", "<label>", "<command>")` | `"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/add-context-button.sh" <id> <label> <command>` |
| `addButton("<id>", "<label>", "<command>", "<color>")` | `"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/add-context-button.sh" <id> <label> <command> normal <color>` |
| `addStickyButton("<id>", "<label>", "<command>")` | `"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/add-context-button.sh" <id> <label> <command> sticky` |
| `addStickyButton("<id>", "<label>", "<command>", "<color>")` | `"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/add-context-button.sh" <id> <label> <command> sticky <color>` |
| `addLaunchButton("<id>", "<label>", "<taskId>")` | `"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/add-context-launch-button.sh" <id> <label> <taskId> "" normal` |
| `addLaunchButton("<id>", "<label>", "<taskId>", "<subtaskId>")` | `"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/add-context-launch-button.sh" <id> <label> <taskId> <subtaskId> normal` |
| `addLaunchButton("<id>", "<label>", "<taskId>", "<subtaskId>", "<color>")` | `"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/add-context-launch-button.sh" <id> <label> <taskId> <subtaskId> normal <color>` |
| `addStickyLaunchButton("<id>", "<label>", "<taskId>")` | `"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/add-context-launch-button.sh" <id> <label> <taskId> "" sticky` |
| `addStickyLaunchButton("<id>", "<label>", "<taskId>", "<subtaskId>")` | `"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/add-context-launch-button.sh" <id> <label> <taskId> <subtaskId> sticky` |
| `addStickyLaunchButton("<id>", "<label>", "<taskId>", "<subtaskId>", "<color>")` | `"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/add-context-launch-button.sh" <id> <label> <taskId> <subtaskId> sticky <color>` |
| `removeButton("<id>")` | `"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/remove-context-button.sh" <id>` |
| `clearButtons()` | `"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/clear-context-buttons.sh"` |

### Rules

- **No research.** Never look up whether the command exists, whether a similar button is already configured elsewhere (e.g. `.claude/commands/`), or what the command does. Just add the button.
- **No confirmation.** Don't ask "should I do this?" — run the script.
- **No narration beyond one short line** acknowledging the action (e.g. "Added.").
- **Sticky vs normal.** `addButton` creates a normal button that auto-clears when the user submits the next message. `addStickyButton` creates a sticky button that survives user messages — remove it with `removeButton("<id>")` or `clearButtons()`, or let the user click it (clicking auto-hides both modes).
- **Color** is optional and one of `accent` (default), `success`, `warning`, `danger`, `neutral`. Pick based on intent: `success` for confirm/approve/deploy, `danger` for destructive, `warning` for "are you sure", `neutral` for low-emphasis. Omit (or use `accent`) for generic actions.
- **Launch buttons** are split buttons that target a task (and optionally a subtask). The button's main label area fires the project's default run configuration for that scope (same as the tasks-list play button); the chevron opens a menu listing every configured run configuration for the scope with title + description per item (same content as the tasks-list dropdown). The IDE derives the menu items from the run-config context — you do NOT pass an options array. When the current terminal is completed/idle, the launch reuses its pane; otherwise it opens a new terminal.
- **Use one launch button per task/subtask.** Emit several separate `addStickyLaunchButton(...)` calls when you want the developer to be able to start multiple tasks — do NOT pack them under a single button.
- **Label format for launch buttons.** Use `Task: "<Title>"` (e.g. `Task: "Open Website URL"`) — never the bare subtask identifier (`P-2`). The identifier is already encoded in the `taskId`/`subtaskId` payload; the label is what the developer reads.

### Examples

User: `addButton("plan", "Create Plan", "/create-implementation-plan")`
You: *(run the script, reply "Added.")*

User: `addButton("deploy", "Deploy", "/devai:deploy", "success")`
You: *(run `add-context-button.sh deploy "Deploy" "/devai:deploy" normal success`, reply "Added.")*

User: `addStickyButton("approve", "Approve plan", "/devai:approve-changes")`
You: *(run `add-context-button.sh approve "Approve plan" "/devai:approve-changes" sticky`, reply "Added.")*

User: `removeButton("plan")`
You: *(run the script, reply "Removed.")*

User: `addStickyLaunchButton("p-22", "Task: \"Subtask Numbering\"", "RELEASE-TASKS", "P-22")`
You: *(run `add-context-launch-button.sh p-22 'Task: "Subtask Numbering"' RELEASE-TASKS P-22 sticky`, reply "Added.")*

You decide a sticky approve button is useful after presenting a plan (sticky so it survives the user's next message until they pick a path):
*(run `add-context-button.sh approve "Approve plan" "/devai:approve-changes" sticky` and continue your reply.)*

### Automatic cleanup

- **Click** (either mode, simple or dropdown) — clicking a chip submits its command (or fires its first option, for dropdowns' main label) and removes the chip. Clicking any dropdown menu option also fires that option and removes the chip. You don't need to call `removeButton` after the user clicks.
- **Next user message** (normal only) — typing a message + Enter clears every `normal` button on the terminal. Sticky buttons survive.
- **Terminal close** (either mode) — all buttons for a terminal disappear when its tab closes.

Sticky buttons are otherwise removed only by `removeButton("<id>")` or `clearButtons()`. You don't need to call `clearButtons()` for the normal-message and terminal-close cases above.
