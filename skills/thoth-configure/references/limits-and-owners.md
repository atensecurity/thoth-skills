# Organisation limits and agent owners

Load this when the user wants a rule that no agent may get around, such as "no agent may ever call this tool" or "nothing
over 500 without an admin", or wants to name who owns an agent. Both need platform v0.6.63 or later.

## Organisation limits

Limits apply to every agent that enforces, whatever its own policy, rules or exceptions say. They need a paid plan.

| Limit | What happens |
| --- | --- |
| A blocked tool, by its exact name | The call is refused. The agent keeps running |
| A blocked kind of action, such as `delete` | The same, for tools **declared** with that class. An undeclared tool is not covered |
| The largest amount for one argument of one tool | A call above it, or one whose amount is missing or can't be read, waits for an org admin |

In observe a limit is recorded and never applied. To make limits apply to every agent, the organisation also needs the floor
(see `thoth-policies`).

| Path | How |
| --- | --- |
| Configuration MCP server | `get_org_limits` (admins), then `preview_org_limits` and `commit_preview`. `get_effective_settings` shows the limits as they apply to one agent |
| `thothctl` 0.4.9 or later | `org limits get`; `org limits set --block-tool <tool>`, `--block-class <class>` or `--amount <tool>:<argument>=<max>`; `org limits remove`; `org limits exception set` and `remove` |
| Terraform and Pulumi 0.1.31 or later | The resource and data source `thoth_org_limits`. Exceptions are read-only there |
| Dashboard | **Settings**, **Governance**, **Policy**, the Organisation limits card |

- An API key can add a limit, lower an amount, and shorten or end an exception. Removing a limit, raising an amount or
  letting an agent past one needs a signed-in org admin with a recent second factor. Don't look for a way around a refusal.
- Before adding a limit, read the current ones and tell the user that it reaches every agent. Check the exact tool name, and
  for a class, which tools are declared with it.
- An exception names one agent and one limit, needs a reason, and lasts 720 hours at most.
- In Terraform, limits that exist but are not in the configuration make the create fail. Import first, then plan. Destroying
  the resource removes every limit and exception, so never do it as a clean-up step.

## Agent owners

An owner is a person an org admin names for one agent. An owner sees the agent, may quarantine it with a second factor, and
can't approve its held actions unless the workspace allows self-approval. Only an admin lifts the quarantine. Part of the
Enterprise plan.

| Path | How |
| --- | --- |
| Configuration MCP server | `get_agent_owners`, then `preview_agent_owners` and `commit_preview` |
| `thothctl` 0.4.9 or later | `agents owners get`, `add` and `remove`, with `--agent-id` and `--user-id` |
| Terraform and Pulumi 0.1.31 or later | `thoth_agent_owners`, one for each agent, with `use_thothctl_session = true` |
| Dashboard | The agent's page, the Owners card |

- Naming or removing an owner always needs a signed-in org admin with a recent second factor. An API key is refused.
- Ask the user who the owner is. Never infer one from a name, an email or who registered the agent.
- Say before naming someone that they can no longer approve this agent's held actions. If they were its only approver, the
  user needs another one first.
