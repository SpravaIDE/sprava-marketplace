# Coordinating work

A coordinator is a terminal whose session keeps a graph of the work it looks after. The developer sees the graph above the terminal. Titles, checklists and headings are read from the tasks, so the graph follows them by itself: you only say which pieces there are and what waits for what.

**Starting a piece from the graph is not available yet.** Don't promise that a node will run. To open a terminal for a task, use Launch Task; it opens an ordinary terminal beside this one.

## When

- The developer asks you to coordinate, or to show the work as a graph.
- Don't turn a session into a coordinator on your own for work it can simply do itself.

## The actions

Scripts are in `"${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts/"`. Every one prints the whole graph.

| Action | Script |
|---|---|
| Become a coordinator (harmless to repeat) | `become-coordinator.sh` |
| Add a subtask, or a whole task | `add-node.sh task <taskId> [subtaskId]` |
| Add work that has no task | `add-node.sh session "<short name>"` |
| Remove a node | `remove-node.sh <nodeId>` |
| Make a node wait for another | `set-node-dependency.sh <nodeId> <waitsForNodeId>` |
| Undo that | `set-node-dependency.sh <nodeId> <waitsForNodeId> remove` |

A node's id is `TASK-1` for a task, `TASK-1:2` for a subtask, and `S1`, `S2`… for work without a task. The answer to `add-node.sh` holds the id.

In the answer, each node has a `standing`:

- `done` — its checklist has items and all are ticked;
- `blocked` — it waits for a node that is not done, or for a subtask in `waitsOffGraph`: one its heading names that is unfinished and not on the graph;
- `ready` — neither. A node without a checklist, such as a session, never shows as done yet.

`found: false` means the task or subtask no longer exists. Ask the developer before you remove it.

## Dependencies

- A subtask whose heading says `(blocked by 1, 2)` already waits for those subtasks when they are on the graph. **Don't add these yourself.**
- Add only what the headings don't say, such as an order between two tasks. The checklist file is not changed.

## Examples

Each block starts with this line:

```bash
S="${CLAUDE_PLUGIN_ROOT}/skills/sprava-ide/scripts"
```

**A task by its subtasks.** Read them with `get-task-data.sh`, then add each unfinished one, and the finished ones too when the developer wants the whole picture:

```bash
"$S/become-coordinator.sh"
"$S/add-node.sh" task TASK-1 1
"$S/add-node.sh" task TASK-1 2
```

**Several tasks**, the second after the first:

```bash
"$S/become-coordinator.sh"
"$S/add-node.sh" task TASK-1
"$S/add-node.sh" task TASK-7
"$S/set-node-dependency.sh" TASK-7 TASK-1
```

**Work without a task:**

```bash
"$S/become-coordinator.sh"
"$S/add-node.sh" session "Compare layouts"
"$S/add-node.sh" session "Write the summary"
"$S/set-node-dependency.sh" S2 S1
```

## When the IDE refuses

The script prints the reason and exits 1. Tell the developer; don't report the change as made.

| Answer | Meaning |
|---|---|
| "… is not a coordinator" | Run `become-coordinator.sh` first |
| "… would wait for each other in a circle, A → B → A" | The dependency was not added. Rethink the order, or ask. A task also waits for its own subtasks that have checklist items, so those cannot wait for it |
| "… is already the id of another node" | A task and a session share an id. Remove one of them, or leave this one out |
| "… the heading of … says it waits for …" | It comes from the checklist heading, so it is changed there, not here |
| "Task … not found", "Subtask … not found", "Node … not found" | Wrong id, or the piece is not on the graph |
| "This terminal is not open in Sprava, or it has no session record" | This terminal cannot be a coordinator. Ask the developer to open a new Claude terminal |
| "Sprava cannot read ….graph.json" | The graph file is damaged and was left as it is. Tell the developer its path |
| `Route … not found` | The IDE is older than this plugin and must be updated |
