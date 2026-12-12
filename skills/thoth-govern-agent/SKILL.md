---
name: thoth-govern-agent
description: Put an AI agent's tool calls behind Thoth runtime enforcement with the Python (atensec-thoth), TypeScript (@atensec/thoth) or Go (thoth-go) SDK, so every action is checked before it runs and returns ALLOW, STEP_UP or BLOCK. Use when adding Thoth to an agent, wrapping tools or a tool-dispatch loop, connecting with THOTH_TENANT_ID, THOTH_API_URL and THOTH_API_KEY, or verifying a first governed decision.
license: Apache-2.0
metadata:
  author: Aten Security
  docs: https://docs.atensecurity.com/docs/getting-started/your-agent
---

# Govern an agent's tool calls with Thoth

Thoth evaluates each proposed action before it executes and returns `ALLOW`,
`STEP_UP` (pause for an approver) or `BLOCK` (the dashboard and `thothctl` show
it as `DENY`; SDK code still compares against `BLOCK`). Your job is to make sure every
tool the agent can run goes through the SDK's governed wrapper, with no other
route to the original callback.

## Before you write code

1. Read the current guide for the user's language. Package versions and APIs
   change; take them from the page, not from memory:
   - Python: https://docs.atensecurity.com/docs/sdks/python.md
   - TypeScript: https://docs.atensecurity.com/docs/sdks/typescript.md
   - Go: https://docs.atensecurity.com/docs/sdks/go.md
   - LangGraph: https://docs.atensecurity.com/docs/sdks/langgraph-integration.md
   - Instrumenting an existing agent: https://docs.atensecurity.com/docs/getting-started/your-agent.md
2. Find how the agent actually executes tools: a `.tools` list, a function
   map, a model tool loop, framework dispatch (LangGraph `ToolNode`), or an
   external MCP server. Wrap that execution path. Wrapping only the model
   client is not enough.
3. Confirm with the user which agent ID and exact tool names to use, and that
   their administrator has (or will) configure policy for them. Thoth also
   lists the tools it sees (`thothctl tools list`); confirming what each tool
   does (`thothctl tools confirm`, `preview_tool_declaration`) is what lets
   policy treat it correctly.

## Connection settings

Register the agent first with `thothctl init` (or `thoth init`), which sets
up the agent and its profile, or have an administrator register it
(`preview_agent_registration`, the `thoth_agent` resource). The SDK then
needs three values from the user's tenant, read from the environment:

```bash
export THOTH_TENANT_ID="<tenant-id>"
export THOTH_API_URL="<unified tenant API base URL>"   # not .../v1/enforce, not the GovAPI admin URL
export THOTH_API_KEY="<runtime execute key>"            # load from a secret manager or private file
```

- On a trial or self-serve workspace, register the agent before its first call
  and use the exact agent ID: an unregistered or misspelled ID is refused with
  403 `Register this agent before using the evaluation runtime`, which is not a
  policy decision (see `thoth-troubleshoot`).
- Never write keys into source, config files, examples or logs. Reference
  environment variables or the user's secret manager.
- The agent process gets a runtime **execute** key only. Organization
  read/write keys belong to configuration workflows (Terraform, Pulumi,
  `thothctl`), never to the agent.
- Do not guess hostnames. If a value is missing, ask the user for it.

## Rules that must hold in the code you write

- **Fail closed.** Leave fail-open off, which is the default (`fail_open=False`,
  `failOpen: false`, `FailOpen: false`). It is set in code only: from Python
  0.10.0, TypeScript 0.6.0 and Go 0.1.26 the SDKs do not read `THOTH_FAIL_OPEN`.
  Fail-open can let actions run when no decision was obtained.
- **No bypass.** Never catch a refusal (`ThothPolicyViolation` in Python and
  TypeScript, `*thoth.PolicyViolationError` in Go) and call the raw tool as a
  fallback. Never keep an alternate import or code path to the original
  callback.
- **Reject unknown tools** before dispatch. The model may choose a name and
  arguments; your code dispatches only through the governed map.
- **`approved_scope` is context, not permission.** Listing a tool there does
  not create server policy and does not grant anything.
- **Identity comes from the application.** Set `user_id` / `userId` /
  `UserID` from the identity your application authenticated, never from
  model output. Use a distinct session ID per request or job; don't share one
  process-wide session across users. A client that names no user is recorded
  as the user `system` (Go SDK 0.1.25 or later, as Python and TypeScript do).
- **`STEP_UP` pauses.** Let the SDK's approval flow resolve. Do not run the
  callback while a hold is pending, or after denial, expiry or an error.
- **Observe is set in the workspace, not in code.** An agent's mode
  (`observe` or `enforce`) is set in Thoth for the agent: in the dashboard,
  with `preview_enforcement_mode`, `thothctl agents mode set --agent-id <id>
  --mode observe` or the Terraform resource `thoth_agent_enforcement`. A
  signed-in admin makes that change; an API key cannot move an agent toward
  observe, and the organisation floor can forbid it (see `thoth-policies`). In
  `observe` Thoth evaluates and records every action and answers `ALLOW`, which
  is the safe way to roll an agent out; a new agent is recorded and allowed on
  its first call (reason `observe_mode`). On platform v0.6.54 or later a
  brand-new agent registered without a mode starts in observe (or enforce
  under an enforce organisation floor). Switch to `enforce` once the
  decisions look right; Thoth refuses the switch with
  `agent_scope_required_for_enforce` while the agent has no approved scope
  (see `thoth-policies`), and a scope the SDK sends per call does not count.
- **The SDK's enforcement option is a label only** (from the SDK releases after
  Python 0.10.0, TypeScript 0.6.0 and Go 0.1.26; a breaking change). The SDK
  always applies Thoth's decision: `BLOCK` refuses, `STEP_UP` holds until a
  person decides, whatever `enforcement=` / `enforcement:` / `Enforcement` says.
  Code that sets observe against an agent that enforces in Thoth now has those
  calls blocked or held; set the agent's mode in the workspace instead. Set to
  anything other than `block`, the SDK logs one warning. The Go SDK no longer
  reads `THOTH_ENFORCEMENT_MODE` or `THOTH_ENFORCEMENT`. Earlier SDK versions
  with observe set in code asked Thoth and then ran the tool whatever it
  answered; don't use that to verify, and don't rely on it.
- Keep secrets and unnecessary personal data out of tool arguments, results
  and metadata.

## Workflow

1. Start with one read-only tool and a distinct agent ID.
2. Install the SDK version given in the language guide and wrap the
   execution path using the adapter the guide recommends for the framework.
3. Handle the outcomes:
   - `ALLOW`: run the governed callback and return its result.
   - `STEP_UP`: keep the action paused until the approval flow resolves.
   - `BLOCK`: return a clear, safe refusal or escalate through the approved
     workflow.
   - Authentication, rate-limit or transport error: surface it and fix it. A
     fail-closed refusal caused by an error is not a policy block.
4. Verify with the user against their tenant:
   - one permitted call runs and returns its result;
   - one refused call never executes its callback;
   - both decisions appear in decision history with the expected reason,
     agent, actor and session. On platform v0.6.53 or later Thoth records
     every decision itself, so a decision is there even if the SDK's own event
     was lost; the SDK's event adds the outcome, such as how long the action
     took, and never changes what Thoth decided.
5. Add further tools one at a time, repeating the verification. Re-verify
   after changing tools, policies, SDK versions or identity handling.

For a trial, the first-agent guide uses the `trial-demo` agent with
`demo.read` (allowed) and `shell.exec` (blocked):
https://docs.atensecurity.com/docs/getting-started/quickstart.md. A `BLOCK`
there quarantines `trial-demo`; an administrator restores it under
**Agents → trial-demo → Restore Agent** (or `thothctl agents quarantine lift
--agent-id trial-demo`) before re-running.

## Related skills

- Writing or choosing policy: `thoth-policies`
- Settings as code, keys, the configuration MCP server: `thoth-configure`
- MCP servers used from a desktop client: `thoth-mcp-proxy`
- Unexpected decisions or errors: `thoth-troubleshoot`
- Rolling Thoth out to managed employee machines: `thoth-deploy-fleet`; a machine that is blocked or failing a
  check: `thoth-debug-endpoint`
