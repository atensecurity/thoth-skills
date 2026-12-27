# Where a new agent starts, and why enforce needs a scope

Load this before registering an agent, switching one to `enforce`, or when a change is refused with
`agent_scope_required_for_enforce`, `agent_scope_unavailable` or `agent_history_unavailable`. Both rules need
platform v0.6.54 or later; on an older platform, an agent registered without a mode runs its default policy, which
enforces.

## A brand-new agent starts in observe

- An agent registered without a mode (Terraform or Pulumi `thoth_agent` with no `thoth_agent_enforcement`, the
  dashboard, Ask Thoth, or `preview_agent_registration`) starts in `observe` when Thoth has never governed it: no
  policy, endpoint, discovered record or decided call. Under an organisation floor of `enforce` it starts in `enforce`.
  The registration preview shows the start mode.
- Any other agent keeps its policy and mode. Registering it again, with an API key or as a person, never moves it to
  observe; that stays a signed-in admin's change with a recent second factor.
- Promoting a discovered agent without a mode starts it in `enforce`.
- 503 `agent_history_unavailable`: Thoth could not read the agent's history, so it registered nothing. Retry.

## `enforce` needs an approved scope

- An agent with no approved scope would have every call refused in enforce, so Thoth refuses the switch on every
  path (dashboard, `thothctl agents mode set`, Terraform and Pulumi, Ask Thoth, `preview_enforcement_mode`, and
  registering straight into enforce) with 409 `agent_scope_required_for_enforce`, naming what to set. 503
  `agent_scope_unavailable` means Thoth could not read it: retry.
- What counts as a scope: `approved_scope` on the agent's registration (Terraform `thoth_agent`) that is not empty or
  only `"*"`, or a policy rule that grants `allowed_tools`. A scope the SDK sends per call is not stored and does not
  count.
- A scope or an `allowed_tools` rule does not let a tool run without a hold where no risk model runs (trial, self-serve
  and customer-hosted workspaces): the call is held with `fastml_unavailable`. The agent needs a profile such as
  `safe-default` and each tool declared as `read` or `write`. Agents on dedicated and customer-hosted workspaces start
  without a profile, so check with `list_profiles` before the switch.
- Give the agent a scope first, then ask the person to switch. In Terraform, make `thoth_agent_enforcement` depend on
  the `thoth_agent` that sets `approved_scope`. From provider 0.1.28, destroying a `thoth_agent_enforcement` for an
  agent without a scope leaves it in its current mode with a warning instead of failing.
- Previews show the refusal before commit, and the observe summary never reports an agent without a scope as ready to
  enforce.
- Turning the organisation floor on is never refused, because refusing a tightening would leave the workspace looser.
  Its preview counts the agents in observe that have no scope: under the floor they enforce and every call is refused.
  Tell the person before they confirm.
