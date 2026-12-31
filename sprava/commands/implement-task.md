---
description: Run the whole implementation flow for one task or subtask — plan, implement, review, test in the running app, report. Commits only when the developer ticks "Do fully autonomously".
sprava:
  type: claude
  command: /sprava:implement-task
  label: Implement Task (whole flow)
  description: Plan → implement → review → test → report; commits only when fully autonomous
  scope: task,subtask
  order: 10
  form:
    fields:
      waitAfterPlan:
        type: boolean
        label: Stop for my review after the implementation plan
        default: true
      askOpenQuestions:
        type: boolean
        label: Stop and ask me when a requirement is unclear
        default: true
      runAppTest:
        type: boolean
        label: Test the changes in the running app
        default: true
      fullyAutonomous:
        type: boolean
        label: Do fully autonomously, including commit and push (ask me only what cannot be decided without me)
        default: false
      note:
        type: string
        label: Note for this run (optional)
        multiline: true
---

# Implement Task

Runs the implementation flow for **one** task or subtask end to end in this session: plan, implement, review, test, report. A subagent writes the plan, so this session doesn't carry the cost of studying the code.

**Unless `fullyAutonomous` is on, this command never approves changes and never commits.** Both stay with the developer, who gets an *Approve changes* button at the end.

This file holds only the flow. The rules of a project come from its `CLAUDE.md`, through the sections the plan, implementation and approval commands already read, plus one read here:

| Section of the project's `CLAUDE.md` | Used in |
|---|---|
| § **Implementation Flow** — steps the project adds to a phase of this command, and how it tests in the running app | every step below |
| § Creating Implementation Plan, § Automated Test Strategy | Step 2 |
| § Code Review, § Automated Test Strategy | Step 4 |
| § Before Committing, § Branch Workflow, § Project Layout | Step 8 |

A section may have a similar name. When § Implementation Flow names steps for a phase, run them in that phase, in the order given; a step it says must pass stops the flow when it fails. When a section is absent, run the flow without it: don't search the repository for a replacement.

## Step 0: Read the Options

The launch form delivers every field in `$ARGUMENTS` as JSON. A command typed by hand arrives without it: use the defaults and say so.

| Field | Default | Effect |
|---|---|---|
| `waitAfterPlan` | `true` | Stop after the plan with a *Proceed to implementation* button |
| `askOpenQuestions` | `true` | Ask the developer when a requirement is genuinely unclear |
| `runAppTest` | `true` | Step 5 tests the change in the running app |
| `fullyAutonomous` | `false` | § Fully Autonomous Run |
| `note` | *(empty)* | The developer's own words: extra context, a constraint, where to start |

Print the resolved options as one line, with the note under it when there is one.

**The note governs every step.** Pass it verbatim to the planner and apply it in the work itself. Never reword it, drop it or quietly overrule it. When it contradicts the plan, the checklist or a convention, say so and settle it as an open question.

**Without `askOpenQuestions`**, ask nothing: take the most defensible answer, record it in the Q&A file, and list it in the report.

## Fully Autonomous Run

Applies only when `fullyAutonomous` is true. The tick is the developer's approval of this run's commits, and of its pushes where the project's rules allow them. It covers this run only.

- Treat `waitAfterPlan` as false and `askOpenQuestions` as true: the planner's questions come back to you, and you answer them.
- **Decide yourself.** Look for each answer in the requirements, the code, the project's rules and earlier answers. When none settles it, take the recommended one. Record every answer in the Q&A file and in the report.
- **Ask only what cannot be decided without the developer**, with `AskUserQuestion`: a choice that changes what users get and that no source settles; a change to an agreed requirement; something only they can do, such as a credential; an action that is hard to undo and that the plan doesn't name. First finish everything that doesn't depend on the answer, then ask everything at once.
- The tick does not cover deploying, skipping a hook or a check, force-pushing, or overriding a review. When a permission check refuses an action, report it; never look for a way around it.

## Step 1: Resolve Context and Prepare

1. Use the `resolving-task-context` skill for the issue ID, the subtask ID and the feature directory.
2. This command covers one task or one subtask. When no subtask is given and the task's `to-do.md` has exactly one unfinished subtask, run that one; when it has several, ask which one to run; without `askOpenQuestions`, or in a fully autonomous run, stop and say that a subtask is needed. Never walk the whole checklist. The subtask settled here is the run's subtask in every later step, Step 8 included, whatever `SPRAVA_TASK_ID` says.
3. Note the working tree's state in each component the work may touch, so changes that were there before the run are never taken for yours.
4. Run the steps § Implementation Flow lists before planning, such as moving the issue to its in-progress status or checking its requirements. Tell each one that can ask questions whether it may, in the way it offers (such as a hands-off option): it may not when `askOpenQuestions` is off or the run is fully autonomous. This holds for the project's steps in every later phase too.

## Step 2: Plan

1. Dispatch **one** `sprava:planning-implementation` agent with the issue, the subtask, the feature directory, the plan command `${CLAUDE_PLUGIN_ROOT}/commands/create-implementation-plan.md`, `askOpenQuestions` and the note verbatim. Add nothing else: it finds what it needs itself.
2. **When it returns questions** and `askOpenQuestions` is true, first answer the ones a source already settles and record those in the Q&A file. Ask the rest with `AskUserQuestion`, using the candidate answers it gave (in a fully autonomous run, § Fully Autonomous Run says which). Then resume the **same** agent with `SendMessage` and all the answers, so it revises the plan without studying the code again. Repeat only while it returns genuinely new questions.
3. Do the work it returns under `LEFT FOR CALLER`: the plan steps of the project that need the developer or another agent. Write each result into the plan section it belongs to, before Step 3.
4. Read the finished plan. The rest of the flow runs on it.

## Step 3: Plan Review

Skip when `waitAfterPlan` is false or the run is fully autonomous.

Print the plan's path and the planner's summary, then use the `sprava-ide` skill to add a sticky context-panel button — id `proceed`, label `Proceed to implementation`, command `Proceed with the implementation phase`, color `success` — and **stop**.

The button sends plain text to this terminal, so the run goes on from Step 4 with its options. Never point it at `/sprava:proceed-to-implementation`, which would drop the rest of this flow. Don't print the words "plan ready" either: they make the IDE offer that command. Read the plan again before continuing: the developer may have edited or commented on it.

## Step 4: Implement

Follow `${CLAUDE_PLUGIN_ROOT}/commands/proceed-to-implementation.md`, **Steps 1–5 only**: implement, tests, checklist, code review, implementation overview. Its Steps 6 and 7 are replaced by Steps 7 and 8 here.

- **For a bug**, write or find the automated test that shows it and see it fail before the fix, then pass after it. A test that passes before the fix doesn't catch the bug: correct the test. When no automated test can show it, reproduce the bug by hand first and record how.
- **A requirement the work cannot or should not meet** stops the work that depends on it. Never reword it or quietly build something else: settle it as an open question. With `askOpenQuestions` off, leave it and what depends on it unbuilt and unticked, and list it first in the report.
- Then run the lint, type and test commands the project documents. Every one must be green before Step 5. Fix a red check here; when it was red before your change, say so in the report.

## Step 5: App Test

Skip when `runAppTest` is false.

Test the change the way § Implementation Flow (or a similarly named section, such as "App Testing") says. When it names a skill, use that skill. When the project describes no app test, record the step as *not described by the project* and name what the developer should check by hand; don't invent a way to start the app.

- Run the test in a subagent when the project doesn't say otherwise, so its screenshots stay out of this session. Give it the issue, the subtask, the feature directory, the plan's and overview's paths and the note. It returns only verdicts and report paths.
- Write the scenarios before driving the app: the subtask's visible behaviour, and for a bug its reported steps.
- Each app the change reaches is its own entry, with its own verdict: `passed`, `failed`, `blocked` or `not applicable`. An app that could not be reached is `blocked`, with what would unblock it. `Blocked` is never reported as passed, and no app is dropped silently.
- Fix a failure here as normal work, run the checks again, then have the same agent run the failed scenarios again, with every passed one the fix could affect. A scenario that should run again and didn't is not `passed`.

## Step 6: Bring the Overview up to Date

When code changed after Step 4's review, whether to fix a check or in Step 5, review those changes as Step 4 does and update the overview, its *Files for Review* included. `/sprava:approve-changes` refuses a stale one.

## Step 7: Report and Hand Back

Print a table of the steps — step, status (`done`, `skipped`, `not applicable`, `blocked`, `failed`) and the file it produced — followed by:

- the open questions, assumptions, and answers taken without asking;
- anything found and not fixed, and every check or app test that is not green;
- when the feature directory is a copy (`resolving-task-context` › *A Feature Directory That Is a Copy*): that the task's files are still to be committed in the home project, with its name;
- `"Please review the changes. <short overview>"`.

Then use the `sprava-ide` skill to add a sticky context-panel button — id `approve`, label `Approve changes`, command `/sprava:approve-changes <ISSUE-ID>:<SUBTASK-ID>` (only the issue ID when there is no subtask), color `success` — and **stop**. Don't commit, don't approve, and don't move the issue any further.

In a fully autonomous run, go to Step 8 first: it prints this report at the end, with no button.

## Step 8: Approve, Commit and Push

Only in a fully autonomous run.

**Go on only when** every documented check is green, no blocking review finding is open, no requirement was left unbuilt, every app-test entry is `passed` or `not applicable`, and no question waits for the developer. When the app test was off or the project describes none, that doesn't stop the run, but the report says first that nothing was tested in an app. When a condition doesn't hold and you cannot fix it, **commit nothing**: print Step 7's report with what is missing first, add its *Approve changes* button, and stop.

Follow `${CLAUDE_PLUGIN_ROOT}/commands/approve-changes.md`, with these differences:

- **Push only when the project's `CLAUDE.md` says how its branches are pushed**, in § Branch Workflow or a similarly named section. Otherwise commit locally, and list in the report which repositories were not pushed and anything a § Before Committing step did push. Its default `git push` doesn't apply here.
- **Commit only what this run changed.** Other sessions may work in the same checkout: compare each staged diff with your own changes, and stage only your own lines of a file that also holds someone else's.
- When the project's rules have the work go through merge or pull requests, open one per pushed component as they say, and follow its pipeline when they ask for it. Fix a failure your change caused.
- Its final report comes with Step 7's report: first the commits, what was pushed, and any request's link and pipeline result, then the answers you took without asking.

## Failure Handling

- A step that cannot start is recorded with the reason, and the flow goes on where the next step doesn't depend on it. It never becomes a pass.
- A plan that could not be written, or an implementation that could not be finished, stops the flow. The report still prints, with what is done and what is left.
- When `approve-changes` stops in Step 8, print Step 7's report, starting with what failed, what was already committed or pushed, and any checklist item ticked but not done. Add the *Approve changes* button and stop.
