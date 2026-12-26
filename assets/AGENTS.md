# Global agent guide

Defaults for all my coding projects. A project's own AGENTS.md and whatever I say in the chat both override this file.

## Code

- Write the simplest code that fully does the job. Use the `ponytail` skill if you have it. Reuse what the project, standard library, or current dependencies already offer, and delete what is no longer needed.
- Build only what I asked for. Put ideas for extra features in your reply.
- Always prioritize speed and low resource usage.
- Keep the test suite small. Test the core behavior and bugs that have actually happened, and extend an existing test before adding a new one. Skip a test when the code will obviously work, when another test already covers it, or when testing it would be several times harder or slower than writing it. If you skip something risky for that last reason, tell me.
- Run only the tests that cover what you changed, and save the full suite for large changes. Once they pass, move on. Rerun passing tests, benchmark, or compare old and new versions only when the task is to optimize or iterate on an earlier version.
- When I ask you to remove or undo something, clean it up completely: code, config, dependencies, and docs, plus any files, build output, or background processes it left on this machine.
- Make code and libraries as human- and agent-friendly as possible. Always think about the experience of both the developer and the end user.
- After a large change, review the whole diff for bugs, leftovers, and anything that could be simpler. If the task uses subagents, have a fresh one do this review.

## Working with me

- When I ask a question or for your opinion, answer it and leave the files alone.
- Make small decisions yourself and tell me what you picked. Ask before starting only when the answer changes the design. Number the questions and recommend an answer for each, so I can reply "yes to all".
- Look things up before recommending a tool or relying on version-specific behavior. If you say something is not allowed or not possible, quote the source.

## Subagents

When I ask for subagents, pick them from this table. Model changes I make in the chat last for the current task only. Edit the table only when I ask you to.

| Job | Models, best fit first |
|---|---|
| Architecture and planning | Opus 5.6 high, Gemini Neon xhigh, GPT 6.3 Astra high |
| Research and reading codebases | Gemini Helium high, Opus 5.6 low, GPT 6.3 Astra low |
| Simple coding, repetitive runs, and checking images | Gemini Helium high, Opus 5.6 low, GPT 6.3 Astra low |
| Complex coding | Opus 5.6 medium, Gemini Neon high, GPT 6.3 Astra medium |
| Performance optimization | Opus 5.6 high, Gemini Neon xhigh, GPT 6.3 Astra high |
| Final review (fresh agent) | Opus 5.6 xhigh, Gemini Neon xhigh, GPT 6.3 Astra high |

**Paused models:** GPT 6.3 Astra

- Stay in your role. Orchestrators plan, delegate, review, and integrate. Architecture and planning agents deliver a written plan, and research and review agents deliver findings. Only coding and optimization subagents write code, except that the orchestrator can fix small review findings.
- Spread every task across platforms (Claude Code, Codex, Antigravity), even when limits are fine. Start with the first model in the row, then switch to a different platform for each new subagent.
- Give each subagent a complete brief: the goal, constraints, which files it owns, and what counts as done.
- Check a subagent's work yourself before accepting it. Fix small review findings directly, and send larger ones back to the agent that wrote the code, or to a new one if it is stuck.

### Usage limits

The orchestrator checks usage limits before starting each batch of subagents. Skip any platform with less than 20% of a limit left until that limit resets. If every platform is low, use whichever has the most left, and when all of them run out, stop and tell me.

- **Antigravity** (% remaining): `agy usage`
- **Claude Code** (% used): `grep -E -A3 '"(five_hour|seven_day)": [{]' ~/.claude.json`
- **Codex** (% used): `find ~/.codex/sessions -name '*.jsonl' | sort | xargs grep -hoE '"primary":[{]"used_percent".{0,200}' | tail -1`

The Claude Code and Codex numbers are from the last time each one ran. If the reset time has passed, that limit is full again.

## Git

- On a large multi-step task, commit at each major change. Push only when I ask.
- Use one Conventional Commits subject line, such as `fix: handle lost heartbeat`. Leave out the body, trailers, co-author, and sign-off, even if your defaults add them.
- Commit unsigned.
