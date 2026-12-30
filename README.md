# Sprava Marketplace

Claude Code marketplace shipping two plugins for working inside the [Sprava IDE](https://github.com/SpravaIDE/sprava-ide):

- **`sprava-ide`** — the `sprava-ide` skill (HTTP API helpers for talking to the IDE from inside a terminal: open files, manage tabs, context-panel buttons). Required for the IDE to work end-to-end.
- **`sprava`** — slash commands (`/sprava:implement-task`, `/sprava:create-implementation-plan`, `/sprava:create-subtask`, `/sprava:approve-changes`, `/sprava:proceed-to-implementation`, `/sprava:question`) and authoring skills (`writing-implementation-overview`, `writing-files-for-review`, `resolving-task-context`, `creating-sequence-diagram`).

The IDE detects whether each plugin is installed on start and shows install instructions if either is missing.

## Running a whole task: `/sprava:implement-task`

Plans, implements, reviews and tests one task or subtask in one session, then reports. It stops for your review after the plan and before the commit, unless you change that in its launch form. "Do fully autonomously" is off by default; with it on, the command also commits, and pushes only when your project's `CLAUDE.md` says how.

It works in any project. To add your own steps, describe them in a § **Implementation Flow** section of the project's `CLAUDE.md`:

```markdown
## Implementation Flow

- **Before planning:** move the issue to In Progress with the `updating-status` skill.
- **App test:** use the `testing-the-app` skill. The web app and the mobile app are tested separately.
```

Reviewers, test strategy, steps before committing and push rules come from the sections the other commands already read: § Code Review, § Automated Test Strategy, § Before Committing, § Branch Workflow.

## Install

```
/plugin marketplace add git@github.com:SpravaIDE/sprava-marketplace.git
/plugin install sprava-ide@sprava-marketplace
/plugin install sprava@sprava-marketplace
```

Local development install:

```
/plugin marketplace add file:///path/to/sprava-marketplace
/plugin install sprava-ide@sprava-marketplace
/plugin install sprava@sprava-marketplace
```

## Runtime requirements

The IDE-action commands and the `sprava-ide` skill rely on these environment variables, set by the IDE when it spawns a terminal:

- `SPRAVA_PORT` — IDE server port (used to reach the local HTTP API)
- `SPRAVA_PROJECT_ID` — active project id
- `SPRAVA_TASK_ID` — current task id (optional; set when the terminal is task-scoped)
- `SPRAVA_TERMINAL_ID` — current terminal id (used by `/approve-changes` to mark the tab completed)

The helper shell scripts behind the skill actions (e.g. `set-terminal-completed.sh`) ship inside the `sprava-ide` plugin at `skills/sprava-ide/scripts/` — the IDE installs nothing into `~/.claude/`.

## Tests

`bash tests/sprava-ide-scripts.test.sh` runs every `sprava-ide` helper script against a stub IDE Server (needs `node` and `curl`): a refused call must exit non-zero with the IDE's reason, a successful one must print the IDE's answer.
