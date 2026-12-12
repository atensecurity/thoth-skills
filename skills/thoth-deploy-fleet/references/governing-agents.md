# How Thoth governs agents on an endpoint, and what it cannot do today

Load this when an administrator asks "which agents does Thoth cover", "what can it not see", or "will it
find agents we don't know about". Answer from this page. Do not imply coverage that is not listed as shipped.

## The rule behind everything

Thoth decides before a tool call runs, so it needs an interception point **in the path of the call**. Every
shipped control sits at such a point: a hook the agent's own product runs, an SDK wrapper, or the MCP proxy. An
agent with none of these is not governed, and Thoth has no sensor on the machine that finds it.

## Shipped: interception points by agent type

| Agent | How Thoth governs it | What Thoth sees | Limits you must state |
| --- | --- | --- |
| Claude Code built-in tools (`Bash`, `Read`, `Edit`, `Write`, MCP tools) | The `thoth hook claude-code` `PreToolUse` hook, put in managed settings by your device tool (`thoth hook install claude-code`, or the deployment kit). | Tool name and arguments before the call runs: `ALLOW`, `STEP_UP` (held) or `BLOCK`. Shell commands are classified best-effort. | Needs a reachable enforcer (see the gate below): a customer-hosted or dedicated stack by default, or the shared runtime with `--runtime shared` on thoth 0.4.2 or later. On the shared runtime the hook sends no device identity, so per-device quarantine does not apply there. A developer can remove or bypass the hook by editing their own settings or starting Claude Code with other settings; managed settings narrow this, and `thoth hook doctor` detects it but does not prevent it. Never sees tool output. Not seen: scripts, aliases, `python -c`, nested agents, other editors. The hook has been run against stub hooks on Claude Code 2.1.292 and 2.1.323, not yet end to end with a live Claude Code and enforcer. Docs: https://docs.atensecurity.com/docs/mcp/claude-code-hook |
| MCP servers used by Claude Desktop, Claude Code or Cursor | The `thoth` MCP proxy wraps the server (`thoth wrap-config`); see `thoth-mcp-proxy`. On a trial or self-serve workspace, `--runtime shared` (thoth 0.4.5 or later), with each agent registered first. | Every `tools/call` before it reaches the server. | Only servers launched through the proxy. A server added later outside it is not governed. In shared mode the proxy registers no endpoint, so per-device quarantine does not apply. |
| Agents you write (Python, TypeScript, Go) | The Thoth SDK around the tool map; see `thoth-govern-agent`. | Every wrapped tool call. | Only wrapped code paths. |
| Browser-based agents | `thothctl browser` manages browser providers, policies and enrollments. Run `thothctl browser --help` and read the docs for what your provider supports. | Depends on the provider. | Do not claim browser-agent coverage until the administrator has tested a provider end to end. |

## Shipped: controls on top of the interception points

- **Observe or enforce per agent** (`thothctl agents mode get|set`). Observe records what would have been decided
  and allows everything.
- **Shadow-agent policy and discovery**: Thoth lists agents that call it without being registered
  (`thothctl agents discovered list`), and an admin can promote (register) or block one. `block` denies every action
  the agent attempts; a registered agent is quarantined instead. Discovery covers **only agents that call Thoth**.
- **Quarantine and the kill switch**: `thothctl agents quarantine set`, `thothctl endpoints quarantine`, and
  `thothctl kill-switch --confirm`, which quarantines every registered agent and every active endpoint and stops
  running sessions. Each needs an admin with a recent second factor. Lifting is separate and explicit.
- **Endpoint and fleet controls**: `thothctl endpoints list|stats|quarantine|set-mode`, `thothctl fleets ...`. An API
  key can tighten an endpoint but not loosen it (platform v0.6.53 or later): lowering its mode, adding agents, and
  quarantining or releasing it need a signed-in admin, and an endpoint a key registers starts in `enforce`, also in dev.
- **Machines with only the hook** (platform v0.6.53 or later, dedicated or customer-hosted): decided under the agent's
  key from the first call, in the agent's mode, with no endpoint record needed. A registered machine that is
  quarantined is still blocked; an unregistered one is contained by quarantining its agent or revoking its key.
- **Fleet enrolment** (thoth 0.4.5 or later, dedicated or customer-hosted): with a fleet enrolment key
  (`thothctl api-keys create --fleet-id <id> --permission enroll`) a machine lists itself in the endpoint inventory
  (`thoth hook enrol`, or automatically on the hook's first use). It only lists the machine; it never changes a
  decision.
- **Behavioural baseline** per agent: learns normal behaviour and proposes; a person accepts or declines; it never
  switches an agent to enforce by itself.

## Hard gate for the Claude Code hook: which enforcer, and can this machine reach it?

By default the hook sends its decision request to `https://enforce.<tenant>.<apex domain>` and cannot be pointed
elsewhere (`THOTH_ENFORCER_URL` is deprecated and ignored). That name exists only for a **customer-hosted or dedicated
stack** (a customer-hosted stack publishes it in private DNS). It does **not** exist for a shared or trial workspace:
on 4 December 2026 the name did not resolve for any shared or trial tenant, and the 0.4.1 hook failed closed with
`enforcer_transport_error` there.

- **Customer-hosted or dedicated stack:** the default applies. Confirm the name resolves from an employee machine
  before any rollout: on thoth 0.4.2 or later `thoth hook install claude-code --print` and `thoth hook doctor` do it
  and send no credential; on 0.4.1 or earlier use `dig +short enforce.<tenant>.<apex>`.
- **Shared or trial workspace, thoth 0.4.1 or earlier:** do **not** describe the hook as working. Decisions go through
  an SDK against `https://api.atensecurity.com`, or upgrade to thoth 0.4.2 or later and use the hook with
  `--runtime shared`. The MCP proxy reaches a trial or self-serve workspace only with `--runtime shared`, from thoth
  0.4.5; do not describe an earlier proxy as working there.
- **Shared or trial workspace, thoth 0.4.2 or later:** `thoth hook install claude-code --runtime shared` makes the hook
  ask `https://api.atensecurity.com`. It needs the agent registered first, is refused with a custom apex, a trust
  bundle, a machine that holds a customer trust bundle, or an administrator policy that closes the default domain, and
  sends no device identity (so no per-device quarantine). The 0.4.2 release was checked against the live shared runtime
  on macOS. The deployment kit does not
  write `--runtime shared`, so a managed-fleet rollout on a shared workspace is not available today.

## Planned, not available

State each as "planned, not available" and give no date. Do not build a plan that depends on any of them.

- An endpoint sensor that finds agents on an employee machine without their cooperation (configs, processes,
  connections), and blocks an unknown agent when quarantine is on.
- Enrolment of newly seen endpoint agents with the signed-in user confirming ownership from a notification, and a
  device-held enrolment credential instead of a key a person creates. (Fleet enrolment with a key an admin creates,
  above, lists a machine; it does not do this.)
- Risk profiles built from endpoint telemetry about what an agent does.
- Per-user sign-in for the hook on a customer-hosted keyless stack: the hook does not renew a sign-in, so it would
  block when the sign-in token expires (see `thoth-deploy-fleet`, credential path). `thothctl`'s own working session
  (thothctl 0.4.6, platform v0.6.54 or later) does not change this.
- Whether `kill-switch` also stops an agent that is **not registered** has not been verified. Do not promise it. An
  endpoint quarantine cannot apply to a machine with no endpoint record.

## What to tell the administrator when they ask "is everything covered?"

No. List what is covered above, name the interception point for each, then say which agents on their machines
are outside it (other editors, Cursor and Codex without the proxy, a plain terminal, Claude Desktop outside the
proxy, nested agents, scripts that call a model directly) and that Thoth cannot see them today. Offer the
controls that do exist: managed settings so the hook cannot be quietly replaced, discovery of agents that call
Thoth, and quarantine.
