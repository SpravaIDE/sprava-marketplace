---
name: resolving-task-context
description: Resolves the current task's issue ID and subtask ID from SPRAVA env vars or session name, and documents the feature-directory conventions (layout, key files, to-do.md shape). Use at the start of any command that needs task context.
---

# Resolving Task Context

Determines the current task's issue ID and subtask ID and documents the feature directory's plugin-level conventions.

## Resolving the Task

1. Check SPRAVA env vars:

   ```bash
   echo "SPRAVA_PORT=${SPRAVA_PORT:-not set}"
   echo "SPRAVA_TASK_ID=${SPRAVA_TASK_ID:-not set}"
   ```

2. If `SPRAVA_TASK_ID` is set, use it as the task identifier.
3. Otherwise, read the current session name to get the task identifier.
4. Extract the issue ID (e.g., `DEVAI-MCP`, `REQ-068`, `FIX-44`) and optional subtask ID (e.g., `P-1`, `P-9.1`) from the identifier. The format is `<ISSUE-ID>:<SUBTASK-ID>` when a subtask is present.
5. Feature directory: `.sprava/features/<ISSUE-ID>/`.
6. Find out whether that directory is a copy, see below.

## A Feature Directory That Is a Copy

A task can run in a further directory of its project. The feature directory there is then a **copy**: Sprava keeps it in step with the one in the task's home project, where the task's files belong.

Ask Sprava with the `sprava-ide` skill's `getTaskData()`, with `SPRAVA_TASK_ID=<ISSUE-ID>` set for that call when a command was given another task than this terminal's. The answer's `copyOf` holds the home project's `name` when the directory is a copy; it is `null` or missing when it isn't. Ask again before each commit: the directory can be taken from its project while you work, and the files here are then the directory's own.

When it is a copy:

- Read and write the files in this feature directory as usual. Sprava carries them to the home project.
- Never look for the home project's folder, and never write there.
- **Never commit the feature directory**, not even files of it that git shows as changed, and never force-add it. It is committed in the home project.
- **When `git pull`, `git merge` or `git checkout` stops with "Your local changes to the following files would be overwritten"** and names files of this directory, while `git status` shows no change: Sprava hides the files of a copy from git, and these have edits. Nothing is broken and nothing is lost. Ask the developer to pull with Sprava's own Pull in the IDE, which keeps the edits. Never get round the message with `git reset --hard`, `git checkout -f`, `git stash` or `git update-index`, and never delete the files: that can lose the edits.

When `SPRAVA_PORT` is not set, or Sprava can't be reached, go on as if it were no copy. When git ignores the feature directory in that case, don't force-add it either.

## Feature Directory Conventions

Feature directories live under the host project's config directory in `.sprava/features/`. The directory name matches the issue ID (e.g. `FEAT-001`, `REQ-068`, `RELEASE-TASKS-2`).

### Layout

```
.sprava/features/
└── <ISSUE-ID>/
    ├── implementation-plan.md                        # Issue-level technical approach
    ├── <subtask-id>-implementation-plan.md           # Per-subtask plan (e.g. P-1-implementation-plan.md)
    ├── to-do.md                                      # Subtasks with checklists
    ├── implementation-overview.md                    # Summary of completed work (issue-level)
    └── <subtask-id>-implementation-overview.md       # Per-subtask overview
```

A feature directory may also hold ad-hoc Q&A files, screenshots, and other artefacts produced during implementation.

### Key Files

- **`implementation-plan.md` / `<subtask-id>-implementation-plan.md`** — Technical approach and design decisions. Created by `/sprava:create-implementation-plan`.
- **`to-do.md`** — Subtasks with checklists. See the template below.
- **`implementation-overview.md` / `<subtask-id>-implementation-overview.md`** — Summary written after a (sub)task ships. Must include a `## Files for Review` section with markdown links.

### Subtasks

A **subtask** is a discrete unit of work inside an issue. Subtasks live exclusively in `to-do.md` — each `## ` heading in that file is one subtask, and any `### ` heading nested under it is a sub-subtask. The heading's leading token is the **subtask ID** — `1`, `P-1`, `P-9.1`, `REVIEW-2.1` — and that ID is what ties the rows of the feature directory together:

| Subtask artefact          | File name pattern                                  |
|---------------------------|----------------------------------------------------|
| Entry in `to-do.md`       | `## <subtask-id>. <title>` (with checklist below)  |
| Implementation plan       | `<subtask-id>-implementation-plan.md`              |
| Implementation overview   | `<subtask-id>-implementation-overview.md`          |

Each subtask's body is a checklist (`- [ ]` items) of the concrete steps the implementer takes; the last two items are always the trailing "Wait for review" / "Commit" pair (or the project's override — see below). Working a subtask means ticking those boxes one by one. The subtask is **done** when every checklist item — including the trailing pair — is checked.

A heading may end with a **Dependency Clause**, `## 3. Build the report (blocked by 1, P-2)`: the subtask waits for the named subtasks of the same task. The IDE keeps the clause out of the subtask title and warns before a launch or a drop of the subtask while any named subtask is not completed. When you rewrite a subtask's heading, keep the clause (and a trailing `@assignee`, which comes after it).

Tasks ship subtask-by-subtask: each one gets its own plan, its own overview, and its own commit. The issue-level `implementation-plan.md` / `implementation-overview.md` (no prefix) are used only when the issue has no subtasks.

### `to-do.md` Template

```markdown
# <ISSUE-ID> <Title>

## 1. <First subtask title>

- [ ] <Implementation step>
- [ ] <Implementation step>
- [ ] Wait for review
- [ ] Commit

### 1.1 <Sub-subtask title>

- [ ] <Implementation step>

## 2. <Second subtask title>

- [ ] <Implementation step>
- [ ] Wait for review
- [ ] Commit
```

Subtask IDs may be plain numeric (`1`, `2.1`) or carry a letter-dash prefix (`P-1`, `REVIEW-2.1`). The prefix is whatever the existing file already uses — see `/sprava:create-subtask` for the numbering algorithm.

The trailing items (`Wait for review`, `Commit`) are the DevAI default. Projects may override them via their `CLAUDE.md` § **Subtask Template** — when that section is present, it is authoritative.
