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
- An approval covers one call. To let calls like it run for a limited time, load `references/allow-again.md`.
- What a declined hold does to the agent (`thothctl agents mode set --after-decline`,
  `thoth_agent_enforcement` `after_decline`) can only be made stricter with an API key
  (`raise` < `stop` < `quarantine`; a shorter `after_decline_minutes` is softer); a
  signed-in admin softens it. Platform v0.6.53 or later.
- A hold expires 15 minutes after it is raised, or 5 when Thoth's risk model also
  called for review. On platform v0.6.54 or later every hold records `expires_at`,
  and a pending hold past it is listed as `expired`: it can no longer be approved and
  its action did not run. `thothctl approvals list` and `approvals get` (0.4.6 or
  later) print it as `Expires`; `--status pending` leaves expired holds out and
  `--status expired` lists them. An expired hold needs a new call, not an approval.
- When the caller does not wait for the decision (the Claude Code hook by default, or
  an MCP client after the proxy returns the held action), the user retries the call
  after approval. On platform v0.6.54 or later the same call (same agent, user,
  endpoint, session, tool and argument values, held for the same reason under the same
  policy) runs once if retried before the hold would have expired; its decision is
  `ALLOW` with reason `approved_hold_retry` and names the approval. A second retry is
  held again, a call policy now refuses is still refused, and an approval is never
  reused for a hold raised by a declined action, a session rule, an outside or
  unresolved recipient, a sequence of calls or a quarantine. When the hook hashes tool
  arguments, the retry matches only with `THOTH_DATA_HANDLING_SALT` set (or the hook
  installed with `--wait-seconds`). Never retry for the user to get around a hold;
  retry only the approved call, once.
- On a trial or self-serve workspace, held actions reach Slack through the Thoth app once a Thoth admin
  connects it; on a paid plan the named reviewers approve or deny there, and on a trial the message links to
  Thoth, where an admin decides. Setting it up and testing it: `thoth-configure`,
  `references/slack-approvals.md`.
- **Approving a policy exception from Slack is confirmed in Thoth** (platform v0.6.55). Approve on an exception
  request in Slack sends the person a private Confirm in Thoth link; they open it signed in as themselves and confirm
  as a workspace admin with a recent second factor. The link works once and expires after 10 minutes. A Slack
  reviewer who is not an admin cannot approve an exception from Slack. On a customer-hosted deployment Slack shows the
  `thothctl exceptions review` command to run instead. Deny and Request changes still work directly in Slack, and no
  setting lets Slack approve an exception on its own. Never open or confirm the link for the person.
- **`thothctl confirm`** (thothctl 0.4.7) is how a person confirms, in their own terminal, a change they asked for
  through an MCP client on a deployment without a dashboard: with no argument it lists their pending confirmations,
  with the short code Thoth sent them (for example in a Slack direct message) it shows the change, asks them to type
  `confirm` and to sign in again for that one change. It refuses an API key and needs an interactive terminal; the
  person runs it, never you.
- On a customer-hosted deployment with its own Slack app connected (platform v0.6.54,
  `slack_approvals` mode `self_hosted`, off by default), a person decides from Slack
  only as themselves: they run `/thoth link` in Slack and enter the one-time code with
  `thothctl slack link <code>` (thothctl 0.4.6; a fresh sign-in whose verified email
  matches the Slack account; refused with an API key). A link lasts 30 days and grants
  nothing alone: the person must also be on the approver list. `thothctl slack links
  list` and `slack links unlink` show and remove links (an org admin sees and removes
  anyone's; MCP `list_slack_links`, `preview_slack_link_removal`). A linked approver can
  deny from Slack; approving from Slack is off until a signed-in org admin with a fresh
  sign-in sets `held_action_slack_approval` to `allow` (`preview_org_security_settings`, or
  `thothctl settings security set --held-action-slack-approval allow` with thothctl 0.4.7, which asks
  for the fresh sign-in). A key, and so Terraform or Pulumi, can only set it back to `require_fresh_sign_in`.
  It is the admin's decision; never turn it on for them. Aten's official Slack app on a
  customer-hosted deployment is planned, not available.
- The Claude Code hook labels a call that writes to a place that runs code later
  (a git hook, shell start-up file, MCP or hook configuration, CI workflow) as
  `persistence_write`, and the enforcer holds it (reason `persistence_write_step_up`;
  in observe it is recorded as would-have-held). Needs thoth 0.4.3 and platform
  v0.6.50 or later. This is best effort, not containment: it reads one call's text,
  cannot see links, aliases, scripts or files an earlier call made, a place it does
  not name is not held, and on Windows it does less (a PowerShell call never gets it).
  Read Known limits in the thoth 0.4.3 release notes before relying on it.
- **Held, and changed by Thoth** (thoth 0.4.8): when Thoth holds a Claude Code call and also removes sensitive values
  from its arguments, the hook blocks it at once and says to remove those values, because an approval could not apply to
  the original call. Take the values out and make a new call; don't wait for an approval.
