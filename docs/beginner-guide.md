# Start here: your first agentic project

You do not need to know how to code to follow this page. You need a computer,
a free account and one idea. We will use a sleep tracker as the example.

By the end you will have a repository, an agent that works inside it, and a
command that tells you whether the work is good.

## What agentic coding is

A normal chatbot gives you text. An agent can read your files, run commands,
change code and check its own work. You still decide what to build and when to
accept the result.

The agent is only as good as its instructions. This template ships the
instructions, so you do not have to write them.

## 1. Install Freebuff

Freebuff is a free coding agent that runs on your computer. It is a good first
choice because it needs no API key and no payment.

- Download it from <https://freebuff.com/>
- Any other agent that can read Markdown also works. Nothing here is tied to
  one product.

Install it the normal way for your system, then open it once.

## 2. Make your own repository

A repository is a folder that Git tracks, with its full history. Do **not**
copy this template with a plain `git clone`.

A clone keeps the link to this repository. Your first push would then land in
the wrong place, and the setup script would edit this repository instead of
yours.

Use the template button instead:

1. Open <https://github.com/wbrisenold/agent-engineering-template>.
2. Press **Use this template**, then **Create a new repository**.
3. Name it, for example `sleep-tracker`. Choose private if you are unsure.
4. Clone **your** new repository to your computer.

Or do the same with the GitHub command line tool:

```bash
gh repo create <you>/sleep-tracker --template wbrisenold/agent-engineering-template --private --clone
cd sleep-tracker
```

Check which repository you are in:

```bash
git remote -v
```

The address must contain **your** name, not `wbrisenold`.

## 3. Open it and start the first session

Open the repository folder in Freebuff. Start a new session in that folder.

You can type "start" to let the [Pilot](agents/pilot.md) begin the setup. A
message with the stack and the first slice is faster, because the agent does
not have to ask.

Say what you want, like this:

```text
Initialize this repository as a TypeScript command line app for tracking
sleep. Use Node 22 and pnpm.

First slice: add a night with the hours slept, and list the last 7 nights.
```

That one message gives the agent the stack and one small piece of work.

## What happens next

The agent follows the instructions in `AGENTS.md`. In order, it should:

1. Read the instructions and the policy. It also reads the audit rules, the
   routing table and the context rules.
2. Run `./bin/tpl capabilities` and `./bin/tpl context status`. These report
   what the session can do. Nothing is assumed.
3. Audit your request. It lists your requirements, looks for code that already
   exists, and notes what it must not touch.
4. Ask you only what it cannot find out itself. With the message above, that is
   usually nothing.
5. Write `config/project.env` with the build, test and lint commands for your
   stack. This file stays out of Git.
6. Run `./scripts/init-repo.sh`. That creates five issue labels and turns on
   issues in **your** repository.
7. Follow the `setup-matt-pocock-skills` skill once. It completes the GitHub
   tracker, the five labels and where the glossary and decisions live. It
   creates only the labels that are missing.
8. Run `./bin/tpl check`. That is the quality gate. It must pass.
9. Build the first slice, then run the gate again.
10. Offer to commit. It does not push without your word.

If the agent skips step 3 or step 8, stop it and ask why. That is the point of
the template.

## 4. What the agent does on every prompt

You do not repeat this. It is in the files.

| Rule | What it means for you |
| --- | --- |
| Audit | Every request gets a check before and after the work. Small work gets a light check. |
| Ponytail | The smallest change that fully works. No extra libraries. |
| Caveman | Short, exact answers. Paths and errors stay exact. |
| RTK | Long command output is shortened, with the exit status kept. |
| Context | Long work writes a checkpoint to disk, so a lost chat does not lose the task. |
| Roles | Nine role prompts, such as orchestrator, auditor, reviewer and researcher. The agent reads one when you delegate. |
| Evals | A separate runner tests an agent against a fixed task. You do not need it on day one. |

## 5. The commands you will see

These are the whole interface. Run them yourself at any time.

```bash
./bin/tpl doctor      # is this machine ready?
./bin/tpl check       # the quality gate: all checks must pass
./bin/tpl status      # where am I, what is dirty, what is installed
./bin/tpl capabilities # what can this session do?
./bin/tpl context status # optional context engine, and its state
./bin/tpl clean       # remove build output only
```

`doctor` and `status` change nothing. `check` is the one to trust before you say
"done".

## 6. The daily loop

1. Open the repository in the agent.
2. Describe one small piece of work.
3. Let the agent audit, implement and run the gate.
4. Read its short report. Ask about anything it did not check.
5. Commit when you are happy. Push when you mean to share.

One piece at a time beats one giant request. A big request hides mistakes.

## 7. Words you will hear

- **Harness**: the program you type into, such as Freebuff or Claude Code. It
  supplies the tools. The model supplies the thinking.
- **Model**: the AI itself, for example DeepSeek or Grok. You choose it inside
  the harness. The template never pins one.
- **Agent**: the model plus its instructions and tools, working in your folder.
- **Context window**: how much text the model can hold at once. When it fills,
  older text is dropped.
- **Checkpoint**: a small file on disk that keeps the task, the open problems
  and the next action. It survives a lost chat.
- **Hook**: a small command the harness runs around a tool call. It can store
  large output or ask you to approve something.
- **MCP**: a standard way to give an agent extra local tools. Context Mode uses
  it. It is optional.
- **Gate**: `./bin/tpl check`. It runs your project's checks and the template's own checks.

## 8. Common mistakes

| Mistake | Result | Fix |
| --- | --- | --- |
| Plain clone, then rename the folder | Your first push goes to this template | Use **Use this template** |
| Say only "start" | The Pilot starts, but the stack is still unknown | Add the stack and one slice |
| Ask for the whole app at once | Large diff, weak checks | Ask for one slice |
| Skip `./bin/tpl check` | Broken work looks done | Run it, or ask the agent to |
| Paste secrets into a prompt | They may reach a log | Keep them in your environment |
| Trust a summary | A shortened view hides errors | Ask for the raw failure |

## 9. Next steps

- Full setup detail: [getting-started.md](getting-started.md).
- How the agent chooses a route: [agents/routing.md](agents/routing.md).
- The optional context engine: [agents/context-mode.md](agents/context-mode.md).
- Why the template exists: [../README.md](../README.md).

When the first slice works and `./bin/tpl check` passes, you have a project.
Add one slice each day. The gate keeps you honest.
