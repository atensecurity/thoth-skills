# Changelog

All notable changes to the Thoth skills are documented in this file.

## Unreleased

## 0.3.9 - 2026-12-30

The skills follow thoth and thothctl 0.4.12 and platform v0.6.66.

- **A refusal that is not the key's fault.** The endpoint skill recognises when a firewall in front of Thoth refused a call because of what it contains, instead of blaming only the key.
- **Checks before the first call.** It knows that `thoth hook doctor` reports a user id that is not an email address, and that installing the hook needs a binary whose file is named `thoth`.
- **Built-in refusals in the record.** The troubleshooting skill explains what Thoth records when thoth's built-in rules refuse a command, and why older records say it was allowed.
- **Simulating an observing agent.** The policies skill reads `shadow_decision` to say what enforcing would do.

Update: `claude plugin update thoth@atensecurity`, or run the install script again. Details: https://docs.atensecurity.com/docs/agent-skills.

## 0.3.8 - 2026-12-29

The skills follow thoth and thothctl 0.4.11.

- **Commands refused in observe.** The troubleshooting skill recognises the few commands and tools that thoth 0.4.10 and earlier refuse on the machine, also for an agent in observe, and says to update to 0.4.11.

Update: `claude plugin update thoth@atensecurity`, or run the install script again. Details: https://docs.atensecurity.com/docs/agent-skills.

## 0.3.7 - 2026-12-28

The skills follow thoth and thothctl 0.4.10.

- **Tools refused by an older proxy.** The proxy and troubleshooting skills recognise the refusal `defer_missing_context`, which `thoth run` 0.4.9 and earlier give to any tool with a word such as run, create or update in its name, and say to update to 0.4.10.
- **Registering an MCP vendor.** The configure skill knows the `--capability` that `thothctl mcp vendors add` needs from 0.4.10.
- **Why every call is held.** The policies and troubleshooting skills explain that, where no risk model runs, an agent needs a profile and declared tools before its everyday calls run without a hold.

Update: `claude plugin update thoth@atensecurity`, or run the install script again. Details: https://docs.atensecurity.com/docs/agent-skills.

## 0.3.6 - 2026-12-27

The skills follow platform v0.6.63 and the Terraform and Pulumi providers 0.1.31.

- **Limits for every agent.** The configure skill can set tools and kinds of action no agent may use, and the largest amount a call may carry before an org admin approves it. It works through the configuration MCP server, `thothctl` 0.4.9, Terraform or Pulumi. Removing or raising a limit stays with a signed-in org admin. Needs a paid plan.
- **Agent owners.** It can prepare who owns an agent, for a signed-in org admin to confirm. Needs the Enterprise plan.
- **Calls allowed again, in Terraform and Pulumi.** The policies skill knows the read-only list in provider 0.1.31.

Update: `claude plugin update thoth@atensecurity`, or run the install script again. Details: https://docs.atensecurity.com/docs/agent-skills.

## 0.3.5 - 2026-12-26

- **Find the prompt behind an action.** The troubleshooting skill can read the prompt ID on a step of a session's timeline and tell you how to look it up in your own Claude Code logs. Thoth keeps the ID only, never the prompt. It needs platform v0.6.62 and thoth 0.4.9.

Update: `claude plugin update thoth@atensecurity`, or run the install script again. Details: https://docs.atensecurity.com/docs/agent-skills.

## 0.3.4 - 2026-12-26

The proxy skill follows thoth 0.4.9.

- **Claude Desktop with one agent key.** The proxy skill can wrap every MCP server in a file to run as one agent, for a key that belongs to one agent.
- **Files with remote servers.** It can wrap the local servers and leave the remote ones as they are. It tells you which ones Thoth does not govern.
- **Taking Thoth out, or repairing a file.** It can undo the wrapping when you ask, for example when a file was wrapped twice. It says first that the servers' calls are no longer checked, and never does this to get past a refusal.

Update: `claude plugin update thoth@atensecurity`, or run the install script again. Details: https://docs.atensecurity.com/docs/agent-skills.

## 0.3.3 - 2026-12-26

The skills follow thoth and thothctl 0.4.9.

- **Timelines in a terminal.** The troubleshooting skill can read what an agent did in one session or incident with `thothctl investigate timeline`.
- **Allow a held call again with thothctl.** The policy skill shows what a held call offers and gives you the command to approve it. You run it yourself, signed in as an org admin, and type `allow` to confirm. It also lists what is allowed today and can end one early.
- **Check quotes against your policy document.** When your agent drafts rules from a written policy, `thothctl governance policies check-drafts` confirms on your machine that the document contains each quoted sentence, before any draft goes to Thoth. The document is never sent. You still compare what each rule means.

Update: `claude plugin update thoth@atensecurity`, or run the install script again. Details: https://docs.atensecurity.com/docs/agent-skills.

## 0.3.2 - 2026-12-26

The skills follow platform v0.6.62.

- **Allow a held call again.** When you keep approving the same kind of call, your agent can prepare an approval that also lets calls like it run for a limited time, 7 days by default and 30 at most. The policy skill reads what the call offers, asks you what each argument may be, proposes the narrowest choice and shows you the preview. An org admin confirms it in the browser; your agent never does. It also lists what is allowed today and prepares ending it early.
- **Rules from a policy document.** Give your coding agent a written policy and ask for Thoth rules. It drafts them, each beside the exact sentence it comes from, and Thoth checks which it can enforce. Thoth never receives the document. The skill asks you to compare each quote, lists the sentences no rule can express, and never creates a rule before you have read it. Each rule still needs an org admin's approval.
- **What is not there yet.** Both work in an MCP client connected to your workspace's configuration server. In `thothctl` and the Terraform and Pulumi providers they are planned, not available.

Update: `claude plugin update thoth@atensecurity`, or run the install script again. Details: https://docs.atensecurity.com/docs/agent-skills.

## 0.3.1 - 2026-12-26

The troubleshooting skill now reads session timelines. It needs platform v0.6.62 for the full record of calls made through an SDK.

- **What an agent did, step by step.** Ask your agent what happened in a session or an incident, or what one agent did over the last days. The troubleshooting skill reads Thoth's timeline and the agent's activity through the configuration server, tells you what to follow up and the next step for each, and says plainly what the record does not show. It never isolates a session or changes a policy on its own. In Slack, admins on a paid plan can use `/thoth timeline`.

Update: `claude plugin update thoth@atensecurity`, or run the install script again. Details: https://docs.atensecurity.com/docs/agent-skills.

## 0.3.0 - 2026-12-26

The skills follow thoth and thothctl 0.4.8, the Terraform and Pulumi providers 0.1.30 and platform v0.6.60.

- **Rules that follow an earlier call.** Ask your agent to hold a push or an email after an agent has called a sensitive tool. The policy skill explains rules by tool name (`after_tools`) and by the class you declared (`after_class`), lists which of your tools arm a rule, and tests the rule with a simulated session before you rely on it.
- **Rules for a whole class of tools.** The policy skill can write a rule that blocks or holds every call to the tools you declared with a class, for one agent or for all. It says that such a rule matches the tools you declared, not the data in them.
- **Scanning what a tool returns.** The skills explain the optional scan in the Claude Code hook: it runs on the machine, Thoth gets only the kinds of identifier found and their counts, and a rule can then hold a later action. The scan is off unless you ask for it, uses patterns and can miss data.
- **A pilot laptop behind a port forward.** The endpoint skills now use the hook's `--enforcer-port` option for a laptop that reaches a customer-hosted deployment through a local port forward, and explain how to check it.
- **Key files.** The configuration skill says that the Terraform and Pulumi providers now also read the JSON key file that `thothctl` saves.
- **Baselines and held calls.** A new learning window needs 200 actions by default. The policy skill explains why the hook blocks a held call at once when Thoth also removed sensitive values from it.
- **The install script accepts `--dir ./folder`.** It refused a path that starts with `./`. A path with `..` in it is still refused.

Update: `claude plugin update thoth@atensecurity`, or run the install script again. Details: https://docs.atensecurity.com/docs/agent-skills.

## 0.2.0 - 2026-12-13

The skills follow thothctl 0.4.7, the Terraform and Pulumi providers 0.1.29 and platform v0.6.56.

- **Changes a key asks for that loosen security wait for an admin.** When Terraform, Pulumi, a script or an MCP client using an API key loosens a setting such as data handling, the outside-recipient guard, SIEM delivery, a fleet, an MCP vendor, an agent's profile or packs, or device governance, Thoth applies nothing and holds the change for a signed-in org admin. The configuration and troubleshooting skills explain the `pending_approval` answer, the provider error that names the pending change, and how an admin reviews and approves it with `thothctl settings changes` or the configuration server's decision preview, confirmed in the browser. Your agent shows you the change and never approves it for you.
- **MDM and browser provider credentials, and SIEM set-up with a key.** Only a signed-in admin changes an MDM or browser provider's settings (`device_config_needs_person`). With a key, a new SIEM destination or alert webhook takes two steps: the token first, then the destination change for an admin to approve.
- **Check that enforcement works.** The troubleshooting skill runs `thothctl verify enforcement`, which sends Thoth's reserved self-test action, `thoth_self_test_block`, for an agent and checks the answer matches its mode, with no real data and no rule written, and explains what a failure means.
- **Confirming from your terminal.** `thothctl confirm` lets you confirm a change you asked for through an MCP client on a deployment without a dashboard. It is always your step: it asks you to type `confirm` and sign in again.
- **Slack with the Thoth app.** The Slack app is called Thoth, with `/thoth`. On a paid plan, people decide held actions in Slack and can use Explain, `/thoth explain` and `/thoth pending`; a trial gets the notifications, `/thoth help` and `/thoth status`, and decides in Thoth. Approving a policy exception from Slack is confirmed in Thoth by an admin. On Slack Enterprise Grid an org admin can install the app across the whole organization.
- **Slack approvals with the official app, step by step.** On a trial or self-serve workspace, your coding agent (Claude Code or Codex) walks you through connecting the Thoth Slack app, choosing the approvals channel and, on a paid plan, the reviewers, then a test with a held action from a test agent: you see it in Slack, a reviewer denies or approves it, and the decision shows in `thothctl`. It explains what each plan can do and what to check when a message does not arrive or a reviewer cannot be chosen.
- **Enterprise overview.** A new skill, `thoth-enterprise-overview`, tells your agent what an Enterprise deployment is, what to have ready, the order of the work and which skill covers each part. The detailed onboarding pack for a deployment comes from Aten with the enterprise deployment kit. It links the page at https://docs.atensecurity.com/docs/deployments/enterprise-onboarding, from which your coding agent installs the skills and your kit, checking each first.

Update: `claude plugin update thoth@atensecurity`, or run the install script again. Details: https://docs.atensecurity.com/docs/agent-skills.

## 0.1.25 - 2026-12-12

The skills follow thothctl 0.4.6 and platform v0.6.54.

- **When a hold expires, and retrying an approved call.** The policy and troubleshooting skills say how long a held action waits (15 minutes, or 5 when Thoth's risk model also called for review), that an expired hold is listed as expired and needs a new call, and that an approved call retried in the same session runs once before the hold would have expired. They explain why a retry can be held again, and never change a call to get past a hold.
- **Slack approvals on a customer-hosted deployment.** With your own Slack app connected, each approver links their Slack account with `/thoth link` and `thothctl slack link`, and the skills show how to list and remove links. A link grants nothing without the approver list, and approving from Slack stays off until a signed-in org admin turns it on; the skills never turn it on for you. Aten's official Slack app on a customer-hosted deployment is planned, not available.
- **An approved scope.** The troubleshooting skill now says that an approved scope lets an agent's calls pass the identity check in enforce, and that letting a tool run without a hold needs a policy rule an org admin approves.

Update: `claude plugin update thoth@atensecurity`, or run the install script again. Details: https://docs.atensecurity.com/docs/agent-skills.

## 0.1.24 - 2026-12-12

The skills follow thoth and thothctl 0.4.6, the Terraform and Pulumi providers 0.1.28 and platform v0.6.54.

- **The Claude Code hook sends the agent's key.** From thoth 0.4.6 the hook never uses a sign-in saved on the machine, unless it is installed with `--credential session` for a deployment where each developer signs in. The endpoint skills explain the new message when a machine has no agent key, the credential line in `thoth hook doctor`, and why decisions on an admin's Mac used to be made as that admin.
- **An agent in observe keeps working when Thoth cannot be reached.** The endpoint skills explain the line the hook prints when it lets such a call through, what still blocks, and that a dedicated or customer-hosted deployment needs a trust bundle with its decision receipt key, which needs thoth 0.4.6 on every machine first. They still never add a fallback of their own, and never put an agent in observe to ride out an outage.
- **Self-protection refusals.** The skills explain the hook's new refusal messages, which name the program, what matched and the rule, and say not to rewrite a command to slip past one.
- **Check a trust bundle before you distribute it.** The rollout skill runs `thoth hook trust-bundle verify-live` before a bundle goes to machines, and the endpoint skill reads the doctor's new expiry and next-key warnings.
- **New agents and enforce.** A brand-new agent registered without a mode starts in observe, and switching an agent to enforce is refused while it has no approved scope. The policy, configuration and troubleshooting skills say what to set, and what `agent_scope_required_for_enforce` and `agent_history_unavailable` mean.
- **Signing in to a customer-hosted deployment.** `thothctl auth login` lasts a working session there, `thothctl auth logout` ends it, and the sign-in shows whether it carries a verified email. Per-user sign-in for the hook on laptops stays planned, not available. Key files saved by `api-keys create --json` work with `--org-api-key-file`.
- **Browser policies in monitor block nothing,** and the enterprise kit's one-Mac path, its warning that the managed hook covers every account on a Mac, and explicit account and email for credential delivery are in the rollout skill.

Update: `claude plugin update thoth@atensecurity`, or run the install script again. Details: https://docs.atensecurity.com/docs/agent-skills.

## 0.1.23 - 2026-12-11

The skills follow thoth and thothctl 0.4.5, platform v0.6.53 and the SDK releases that follow Python 0.10.0, TypeScript 0.6.0 and Go 0.1.26.

- **The MCP proxy on a trial or self-serve workspace.** The MCP proxy skill sets the proxy up with `--runtime shared` (thoth 0.4.5 or later), after you register each agent in the workspace. It says plainly what the shared runtime leaves out: no endpoint or fleet for the machine, so no per-device quarantine, no tool inventory and no brokered secrets. The skills no longer say the proxy needs a dedicated deployment.
- **The proxy on your own deployment needs its trust bundle.** On a dedicated or customer-hosted deployment, `thoth run` from 0.4.5 refuses to start without the signed trust bundle for your tenant; the skill says where it is read from.
- **Machines with only the Claude Code hook.** The rollout and endpoint debugging skills say that such a machine is decided from its first call, in the agent's mode, and that you contain one with no endpoint record by quarantining its agent or revoking its key.
- **Fleet enrolment.** Your agent can walk you through a fleet enrolment key (`thothctl api-keys create --fleet-id <id> --permission enroll`) and `thoth hook enrol`, so each machine lists itself in your endpoint inventory, read the `enrolment:` line of `thoth hook doctor`, and build the kit's enrolment key package. Enrolment only lists a machine; it never changes a decision.
- **What an API key can do.** The skills list every step a key cannot take, now including lowering an endpoint's mode, adding agents to an endpoint, quarantining or releasing one, softening what a declined action does to an agent, turning on self-approval and rotating the SDK service key. A key's edit to an active policy rule waits for a person while the current rule keeps deciding, and an endpoint a key registers starts in enforce, also in a development environment.
- **Held actions.** Nobody approves or declines their own held action, now including whoever signed in when it was raised, the agent's owner and the creator of the key that raised it. The skills explain the audited `held_action_self_approval` setting for a workspace where nobody else can approve, and never turn it on for you.
- **Approval providers.** A privileged access provider's decisions are recorded as the provider and accepted only when it is on your approver list's `providers`; the skills say how to add it and what changes in your SIEM records.
- **Approving a policy rule names the revision you reviewed.** `thothctl governance policies decide --decision approve` needs `--revision` from thothctl 0.4.5.
- **Observe is set in your workspace.** The SDK's enforcement option only labels a request; the SDK always applies Thoth's decision. To observe an agent, set its mode in Thoth. This is a breaking change in the new SDK releases, and the skills say so.
- **New troubleshooting entries** for `endpoint_not_registered`, `endpoint_state_invalid`, `Endpoint is registered without this agent`, `policy_rule_revision_required`, a refused approval provider, a refusal by the kill switch or a quarantine (now recorded), long sessions held for review, and an explanation that is not found.
- **Signing in to a customer-hosted deployment.** thothctl 0.4.5 works out where the sign-in returns to, and `--redirect-uri` is on every command that connects. When `thothctl api-keys create` fails without a clear answer, the skills say how to find and revoke a key that may have been created. `thoth hook doctor` reads the key's expiry from `THOTH_API_KEY_EXPIRES_AT`.

Update: `claude plugin update thoth@atensecurity`, or run the install script again. Details: https://docs.atensecurity.com/docs/agent-skills.

## 0.1.22 - 2026-12-11

- **The MCP proxy on a trial or self-serve workspace.** The skills no longer suggest the MCP proxy there. On a trial or self-serve workspace, govern agents with an SDK, or Claude Code with the hook and `--runtime shared` (thoth 0.4.2 or later). The MCP proxy needs a dedicated deployment for now; the MCP proxy, fleet rollout and endpoint debugging skills all say so.
- **The Claude Code hook has a published docs page**, and the fleet rollout skill links to it: https://docs.atensecurity.com/docs/mcp/claude-code-hook.

## 0.1.21 - 2026-12-11

Two skills follow the SDK releases of 11 December 2026 (Python 0.10.0, TypeScript 0.6.0, Go 0.1.26).

- **Govern an agent** no longer tells you to turn on fail-open with an environment variable. Fail-open is off by default and is set in code only; the SDKs no longer read an environment variable for it.
- **Troubleshoot** says that a rate-limited check (HTTP 429) always blocks the call, whether or not fail-open is on.

The install script also handles a machine that already has the Thoth plugin. (0.1.20 was prepared with this change and never published; it is part of this release.)

- **An earlier Claude Code install no longer leaves a half-finished one.** If Claude Code already had the Thoth plugin from the `main` branch and you asked for a release with `--ref` (or the other way round), the script failed at its last step, after it had copied skills for other agents. It now checks what Claude Code has before writing anything, stops, and tells you how to keep what you have or switch. `--dry-run` reports the same thing.
- **The plugin is installed before anything is copied**, so a run that Claude Code refuses for any reason writes nothing.
- **`--dry-run` says "would be installed"** where it used to say the plugin was installed.
- The README shows `--ref` together with `--kit`.

## 0.1.19 - 2026-12-10

No skill changed in this release. What changed is how you install them.

- **One command for Claude Code and Codex.** The install script now sets the skills up for every agent it finds on your machine and says which it found. For Claude Code it runs the official plugin commands when the `claude` command is available, so updates keep working, and copies the skill folders when it is not. For Codex and other agents it copies them into `~/.agents/skills` as before. Choose yourself with `--agent claude`, `--agent codex` or `--agent all`.
- **A release, checked before anything is written.** The script installs the latest released version instead of the `main` branch. Each release now carries the skills as one archive and a `checksums.txt`; the script compares the two and writes nothing when they differ. `--ref vX.Y.Z` installs a release you name, and `--track-main` is the explicit way to follow `main`, with no check.
- **Read it before you run it.** Each release also carries the install script itself, listed in `checksums.txt`, so you can download it from a release, check it, read it and then run it. We recommend that for an Enterprise deployment. The README says what these checks cover and what they do not.
- **Skills from an enterprise kit.** `--kit <path>` installs the public skills and any skills in the `skills/` folder of an enterprise deployment kit you were sent, in one run, after checking the kit against the SHA-256 you received and against the kit's own file list. `--kit-only` installs only the kit's. The script never downloads a kit. A kit with no skills is reported, not treated as an error.
- **It says what it did, and removes only that.** The script prints each skill, where it came from and where it was written, and keeps a small list in the skills directory. `--uninstall` removes what is on that list and nothing else; `--uninstall --kit-only` removes only a kit's skills. `--dry-run` runs every check and writes nothing.
- **Careful with your directories.** The script does not write through symbolic links, never asks for `sudo`, never runs what it downloads and never reads or prints a key.
- **Windows.** The script does not run in PowerShell. The README gives the steps: the two `claude plugin` commands for Claude Code, and a download, a checksum comparison and a copy for Codex.

Releases before 0.1.19 have no checksums and cannot be installed with the script. Install or update: `curl -fsSL https://raw.githubusercontent.com/atensecurity/thoth-skills/main/install.sh | sh`, or `claude plugin update thoth@atensecurity`. Details: https://docs.atensecurity.com/docs/agent-skills.

## 0.1.18 - 2026-12-10

- **When a machine's key stops working.** Your agent recognises the Claude Code hook's new message, "this machine's Thoth key was not accepted", and the separate one for a key that is not accepted for one call. It tells you that the message cannot say whether the key expired or was revoked, that the call stays blocked until a new key is delivered, and where an admin reads which it was.
- **See an expiry coming.** The skills read the `key:` line of `thoth hook doctor`, which now fails for an expired or refused key, and the days left that `thothctl api-keys list` shows for each key.
- **Key expiry across a fleet.** The rollout skill records the key's expiry date in the Jamf key package, and the debugging skill reads the new `key=` field and the statuses `key-expiring`, `key-expired` and `key-rejected` (exit codes 16, 17 and 18) from the verify scripts and the Jamf extension attribute. Aten has checked these with automated tests and has not yet run them on a Mac enrolled in a device management tool; the skills say so.
- **Version numbers that mean what they say.** Thoth reports a device's proxy version only when the device, your device management tool or an admin stated it. A device synced from Jamf or Intune reads as unknown until the proxy on it reports a version, and your agent no longer calls an unknown version up to date.
- **Fleet rollouts are records.** A rollout records the version a fleet should reach. Thoth does not install software on devices: your device management tool does.
- **Who created a key.** An admin's key list says who created each key, by user ID or key ID and never by email.
- **How an unverified approver is treated.** A signed-in admin can read whether an approver whose email Thoth cannot verify is refused or allowed on their workspace.

The key messages, the `key:` line and the days left need `thoth` and `thothctl` 0.4.4 or later. The version sources, the key's creator and the approver read need platform v0.6.51 or later; a stack you host has them once it runs that release. Update: `claude plugin update thoth@atensecurity`, or rerun the Codex install script. Details: https://docs.atensecurity.com/docs/agent-skills.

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
