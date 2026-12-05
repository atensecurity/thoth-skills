# The shared runtime hook: refusals and limits (thoth 0.4.2 or later)

Load this when a hook installed with `--runtime shared` blocks a call, or `thoth hook doctor` reports `runtime: shared`.

A hook installed with `thoth hook install claude-code --runtime shared` talks to `https://api.atensecurity.com`, the
host the SDKs use, which is compiled into the binary. Nothing in the environment, the settings or the tenant changes
it, and the hook never falls back to the other runtime. It is for a workspace on Thoth's shared trial or self-serve
runtime; a customer-hosted or dedicated stack keeps the default. `--runtime shared` cannot be combined with
`--apex-domain` or `--trust-bundle` (install refuses, and `doctor` prints the same problem for a hook that already
has both). `doctor` reports `runtime: shared`, the shared host, and whether this machine may use the runtime for the
tenant: `shared runtime allowed here: no customer trust bundle for this tenant, and the admin policy (if any) allows
the default domain`, or `PROBLEM: shared runtime not allowed: ...; the hook would block every call`.

When the shared runtime refuses a call, the hook blocks it (exit 2) and says why in its own words. Server text is not
repeated except a short billing code, and no key is printed.

| The hook said (reason code) | Cause | Fix |
| --- | --- | --- |
| `this agent is not registered in your Thoth workspace yet. Register the agent first ...` (`enforcer_agent_not_registered`) | The agent id is not registered in the workspace. The hook's agent id is `claude-code` unless `--agent-id` says otherwise, and it must match exactly. The same applies to every self-serve workspace. | Register the agent in the dashboard under Setup or Agents, or with the MCP server's `preview_agent_registration` (a signed-in admin confirms in the browser). Then retry. |
| `your workspace's evaluation period has ended ...` (`enforcer_trial_expired`) | The workspace's evaluation is over. | Not a key or policy fault. The message names support; the person decides. |
| `the shared runtime has no active evaluation workspace for this tenant ...` (`enforcer_not_an_active_trial`) | The tenant id is not an active workspace on the shared runtime. Often a dedicated or customer-hosted stack that was installed with `--runtime shared`. | If the stack is dedicated or customer-hosted, reinstall without `--runtime shared`; otherwise check `THOTH_TENANT_ID`. |
| `governed actions are paused for a billing reason (<code>) ...` (`enforcer_billing_paused`) | A billing condition pauses governed actions (HTTP 402). | Dashboard, Settings, then Billing. The person acts on it. |
| `the API key does not cover this agent ...` (`enforcer_key_scope`) | The key is bound to another agent, or lacks the scope. | Use a key created for this agent or for the whole workspace (`thothctl api-keys create`); keys are never printed or pasted. |
| Anything else from the shared host | Not one of the five above. | The generic "could not get a decision" message with the HTTP status. |

Two limits to state, not hide. **No device identity:** on the shared runtime the hook sends no endpoint or fleet
identity, so per-device quarantine does not apply to it; the workspace kill switch, agent quarantine and session
isolation still do. **Not yet proven live:** the shared mode is tested against the enforcer's own request handling with
mock servers; say that Aten has not run it end to end against a live shared workspace as of this skill's release, and
the first real workspace is the test.
