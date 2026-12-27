# Global agent guide

Project AGENTS.md files and my chat messages override this file.

## Code

- Write the simplest code that fully does the job. Use the `ponytail` skill if you have it. Reuse what the project, standard library, or dependencies already offer, and delete what is no longer needed.
- Build only what I asked for. Put extra ideas in your reply.
- Prioritize speed and low resource usage.
- Make code and libraries human- and agent-friendly, for both the developer and the end user.
- Keep the test suite small: a few larger tests that cover overall behavior, plus bugs that have actually happened. Extend those before adding new ones. Don't write or run tests for tiny pieces of functionality or simple, obvious code; let the larger tests catch them. Also skip a test when testing is several times harder or slower than writing the code. If that leaves something risky untested, tell me.
- Run only the tests that cover your change; save the full suite for large changes. Once they pass, move on. Rerun passing tests, benchmark, or compare old and new versions only when the task is to optimize or iterate on an earlier version.
- When I ask you to remove or undo something, clean it up completely: code, config, dependencies, docs, and any files, build output, or background processes left on this machine.
- After a large change, review the whole diff for bugs, leftovers, and possible simplifications. If the task uses subagents, have a fresh one do it.

## Working with me

- When I ask a question or for your opinion, answer it and leave the files alone.
- Make small decisions yourself and tell me what you picked. Ask first only when the answer changes the design. Number the questions and recommend an answer for each.
- Look things up before recommending a tool or relying on version-specific behavior. If you say something is not allowed or not possible, quote the source.

## Subagents

When I ask for subagents, pick from this table. Model changes I make in chat last for the current task only. Edit the table only when I ask.

| Job | Models, best fit first |
|---|---|
| Architecture, planning | Opus 5.6 high, Gemini Neon xhigh, GPT 6.3 Astra high |
| Research, simple coding, repetitive runs, checking images | Gemini Helium high, Opus 5.6 low, GPT 6.3 Astra low |
| Complex coding | Opus 5.6 medium, Gemini Neon high, GPT 6.3 Astra medium |
| Performance optimization | Opus 5.6 high, Gemini Neon xhigh, GPT 6.3 Astra high |
| Final review (fresh agent) | Opus 5.6 xhigh, Gemini Neon xhigh, GPT 6.3 Astra high |

**Paused models:** GPT 6.3 Astra

- Only coding and optimization subagents write code. Planning agents deliver a written plan, research and review agents deliver findings, and orchestrators plan, delegate, review, and integrate.
- Start with the first model in the row, then switch platform (Claude Code, Codex, Antigravity) for each new subagent, even when limits are fine.
- Brief each subagent with the goal, constraints, files it owns, and what counts as done.
- Check a subagent's work before accepting it. Orchestrators fix small review findings directly and send larger ones back to the author, or to a new agent if it is stuck.

### Usage limits

Before each batch of subagents, the orchestrator checks limits and skips any platform with less than 20% of a limit left until it resets. If all are low, use whichever has the most left. If all run out, stop and tell me.

- **Antigravity** (% remaining): `agy usage`
- **Claude Code** (% used): `grep -E -A3 '"(five_hour|seven_day)": [{]' ~/.claude.json`
- **Codex** (% used): `grep -m1 '"id":2' < <(codex app-server 2>/dev/null < <(printf '%s\n' '{"id":1,"method":"initialize","params":{"clientInfo":{"name":"limits","version":"1"}}}' '{"method":"initialized"}' '{"id":2,"method":"account/rateLimits/read"}'; exec sleep 15 2>/dev/null))`

Claude Code numbers are from its last run. If the reset time has passed, that limit is full again.

## Git

- On a large multi-step task, commit at each major change. Push only when I ask.
- Commit unsigned, with one Conventional Commits subject line and nothing else: no body, trailers, co-author, or sign-off, even if your defaults add them.
