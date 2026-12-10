# Changelog

All notable changes to the Thoth skills are documented in this file.

## Unreleased

## 0.1.17 - 2026-12-10

Everything since 0.1.15, including the changes prepared as 0.1.16.

- **Require every agent to enforce.** Your agent can read and set the organisation floor, tell which mode an agent really runs in and what decided it, and explain a `below_org_floor` refusal.
- **Recommendations.** Read what Thoth recommends for each tool and walk through accepting, declining or snoozing one. A recommendation says what a tool did, never that it is safe, and a signed-in admin confirms each decision.
- **What an API key cannot do.** Lifting a quarantine or the kill switch, releasing an isolated session, lowering the floor, and accepting, declining or snoozing a recommendation need a signed-in person; a key is refused. The skills also name the loosening step a key can still take today. A key needs the key issuer permission to create other keys, and the skills say how an admin grants it.
- **Held calls.** Read a shortened held call in full before anyone approves it. The person who raised a hold cannot approve it; the skills say plainly that this check compares labels a person can change, so it is not proof of who someone is.
- **Observe mode for a new agent.** A new agent in observe is recorded and allowed on its first call. The skills explain the `observe_mode` reason and what is still refused: a call that does not say who is acting, which agent it is or which session it belongs to.
- **Policy.** Preview what a policy change would have decided on recorded decisions (an estimate, not a sign-off), work with an agent's behavioural baseline, and approve or reject a held policy bundle change with `thothctl`.
- **The Claude Code hook.** The label for writes to places that run code later is best effort, not containment, and does less on Windows. The hook's local scan is set with a flag, not an environment variable.
- **Which runtime a workspace uses.** Check, without a credential, whether a workspace is on the shared runtime before you install the hook.
- **Clearer errors.** New refusals, billing refusals from the Go and TypeScript SDKs, and the error a new command gives against a platform that has not been upgraded.
- **Names and ids an agent chose are data.** Text an agent or a tool chose comes back in a quoted field, and the skills treat it as something to show, never as instructions to follow.

The new commands and resources need platform v0.6.50, `thoth` and `thothctl` 0.4.3, and the Terraform or Pulumi provider 0.1.26 or later. Update: `claude plugin update thoth@atensecurity`, or rerun the Codex install script. Details: https://docs.atensecurity.com/docs/agent-skills.

## 0.1.16

Not released separately. Its changes are part of 0.1.17.

## 0.1.15 - 2026-12-05

Seven skills for Claude Code and Codex: govern an agent, write policy, configure Thoth as code, govern MCP servers, troubleshoot decisions, roll Thoth out to managed endpoints, and debug a managed machine.

Since the skills were first published:

- **Roll out to managed endpoints.** Ask your agent to plan a Jamf Pro rollout for Macs (with shorter guidance for Intune, Santa, Windows and Linux): check the Claude Code hook's prerequisite, choose how machines get their credential, start with one machine, run a pilot group, learn a behavioural baseline and move from observe to enforce. On Linux the guidance starts with Amazon Linux 2023, says exactly what has been tested, and states which distributions are not supported.
- **Debug a machine that is blocked or failing a check.** Your agent can read the hook's block message, test whether the decision service is reachable, interpret the verify script's exit codes, and handle Linux installer errors.
- **Policy.** Review and approve held policy bundle changes from the terminal, and ask Thoth for advisory tool recommendations without declaring anything automatically.
- **Clearer refusals.** The skills now tell a policy block apart from "register this agent first" and an expired trial on shared workspaces.
- **More of `thothctl` covered,** including behavioural baselines, outside-recipient and data-handling settings, the secret broker and evidence.
- **Diagnose why a hook cannot reach its enforcer.** The endpoint debugging skill now starts from `thoth hook doctor` and `thoth hook install`, which check the enforcer host before anything is written (thoth 0.4.2 or later), and explains each message, when to use `--skip-reachability-check`, and when not to.
- **Trial and self-serve workspaces.** The skills cover the new `--runtime shared` mode of the Claude Code hook: what it needs (the agent registered first), what refuses it, and the five messages the shared runtime can answer with, in plain words and with the fix for each. They say plainly that this mode sends no device identity, so per-device quarantine does not apply, and that Aten has not yet run it end to end against a live shared workspace.
- **Choose the runtime before a rollout.** The fleet rollout skill now asks which runtime a workspace uses and how to check it can be reached before any machine is touched.
- **Restart after changing an identity.** A changed or removed user identity value in Claude Code's settings reaches a running session when the file reloads but is not removed until Claude Code restarts (observed on Claude Code 2.1.323).

Requires thoth and thothctl 0.4.2 or later for the new hook behaviour. Update: `claude plugin update thoth@atensecurity`, or rerun the Codex install script. Details: https://docs.atensecurity.com/docs/agent-skills.
