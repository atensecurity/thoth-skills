# Holds and approvals

Load this before anyone approves or declines a held call, when setting who approves (people, or an external approval
provider), or when a person is told someone else must approve.

- A held call whose preview was shortened shows its start, its end and the part
  that caused the hold, with a count of what is left out. Read it in full before
  approving: `thothctl approvals get --approval-id <id> --full` prints the call and a
  digest, and `thothctl approvals resolve --decision approve` asks you to type the
  start of that digest (or pass `--reviewed-digest`). The dashboard keeps Approve
  off until the full call is open, and Slack offers no Approve for a call it cannot
  show in full. A call too long to read even in full can only be denied. Never
  approve for the user and never approve a call you have not shown them.
- The person behind a hold never approves or declines it. On platform v0.6.53 or
  later that is the user the action was requested for, the person signed in when it
  was raised, the agent's owner and the creator of the key that raised it, in Slack,
  the dashboard, `thothctl` and MCP, on trial and self-serve workspaces too. Thoth
  also compares the approver's verified email with the hold's user, a machine hook's
  `THOTH_USER_ID` and the agent owner's email, and says someone else must approve.
  With default settings, an approver whose email Thoth cannot verify cannot approve
  a hold raised under an email. Part of this is separation of duties on a label: a
  person can change `THOTH_USER_ID`, so it is not proof of who someone is.
- A workspace where nobody else can approve, such as a one-person trial, can turn on
  the security setting `held_action_self_approval` (`preview_org_security_settings`).
  Only a signed-in org admin with a recent second factor can change it, never an API
  key or Terraform; the change is audited, and each approval it allows is recorded as
  `self_approved` on the approval and in the SIEM stream. It is the user's decision;
  never turn it on for them.
- An external approval provider (PAM) decides only when it is in the approver list's
  `providers` (for example `["okta"]`; a signed-in org admin sets it with
  `preview_approvers` or the API). Its decisions are recorded as the provider,
  `pam:<provider>`, with the name the provider sends kept as `provider_reported_actor`;
  update SIEM rules that match on `decided_by_user_id`. Platform v0.6.53 or later.
- What a declined hold does to the agent (`thothctl agents mode set --after-decline`,
  `thoth_agent_enforcement` `after_decline`) can only be made stricter with an API key
  (`raise` < `stop` < `quarantine`; a shorter `after_decline_minutes` is softer); a
  signed-in admin softens it. Platform v0.6.53 or later.
- The Claude Code hook labels a call that writes to a place that runs code later
  (a git hook, shell start-up file, MCP or hook configuration, CI workflow) as
  `persistence_write`, and the enforcer holds it (reason `persistence_write_step_up`;
  in observe it is recorded as would-have-held). Needs thoth 0.4.3 and platform
  v0.6.50 or later. This is best effort, not containment: it reads one call's text,
  cannot see links, aliases, scripts or files an earlier call made, a place it does
  not name is not held, and on Windows it does less (a PowerShell call never gets it).
  Read Known limits in the thoth 0.4.3 release notes before relying on it.
