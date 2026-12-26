# Rules that follow an earlier call, and rules by declared class

Load this when the user wants "after the agent reads sensitive data, hold the next push or email", "this agent must not
call our sensitive sources", or asks about `after_tools`, `after_class`, `action_classes` or the tool-output scan.
Reference: https://docs.atensecurity.com/docs/operations/policy-rules.md

## Which condition fits

| The user wants | Condition | Needs |
| --- | --- | --- |
| Hold an action after a call to tools they can name | `after_tools`: up to 20 names or patterns (`*`, `?`) | A `tool` or `tool_names` match in the same rule |
| Hold an action after a call to any tool declared sensitive | `after_class: ["sensitive_data_access"]`, the only class accepted today | The same, and platform v0.6.60. Terraform and Pulumi from 0.1.30 |
| Deny or hold every call to tools declared with a class | `action_classes`, alone in its rule, with enforcement `block` or `review` | Platform v0.6.60. Terraform and Pulumi from 0.1.30 |

```bash
thothctl governance policies create --environment dev --name "Hold publishing after a sensitive read" \
  --type scope --enforcement review --applied-to <AGENT_ID> \
  --rules '{"tool_names": ["git_push", "send_email"], "after_class": ["sensitive_data_access"]}'
```

Write it in `dev`, show the user the preview, then promote it. An org admin approves it, as for any rule.

## Say these limits before the user relies on one

- **They match tools, not data.** Thoth looks up the classes the workspace declared for the tool's exact name. A tool
  nobody declared does not arm `after_class` and is not matched by `action_classes`. Declare the sensitive sources first.
- Tools reached through the Claude Code hook arrive as `mcp__<server>__<tool>`. Use the name the agent really sends.
- Only an earlier **allowed** call in the same session arms a rule. A denied call, or a held call nobody approved, does not.
- People who share one key also share its record, so one person's query can hold another's push. Use a key per person,
  machine or agent.
- When Thoth cannot read the record or the declarations, it holds the call. In observe nothing is held; the decision
  records what enforcing would have done.

## Check a rule before relying on it

- `thothctl governance policies arming-tools` (thothctl 0.4.8, platform v0.6.60) lists the declared tools that arm an
  `after_class` rule, and says so when there are none. For one rule, add `--policy-id <ID> --environment prod`. Over MCP it is
  `get_policy_arming_tools`; in Terraform, the data source `thoth_policy_arming_tools`; in Pulumi, `getPolicyArmingTools`.
- A simulation has no session unless you name the earlier calls:
  `thothctl governance policies simulate --environment dev --agent-id <AGENT_ID> --tool git_push --session-tool-call <EARLIER_TOOL>`
  (thothctl 0.4.8; `session_tool_calls` in `simulate_policy`). A replay cannot evaluate these rules and says so.

## The tool-output scan (thoth 0.4.8, platform v0.6.60)

`thoth hook install claude-code --scan-output on` also runs the Claude Code hook after each tool call. It adds a second
way to arm an `after_class` rule: what a tool returned, even from a tool nobody declared. It is off by default, and
`--scan-output off` removes it. It changes nothing unless an `after_class` rule applies.

- It looks for labelled medical record numbers, dates of birth and US social security numbers, on the machine. Thoth
  gets the kinds found and how many, never the output.
- It never blocks the tool that ran, and Claude already has the output. What can be held is the later action.
- Output it cannot scan, such as output over 1 MiB, arms the rule too, so a large build log can hold a later push.
- **Detection is not a guarantee.** It uses patterns and misses unlabelled values, images and unusual formats. Never
  tell the user that output is free of sensitive data because nothing was found; keep declaring sensitive tools.
- `thoth hook doctor` checks that the scan is installed and that the platform accepts its reports.
- Turn it on only when the user asks. On managed machines the setting belongs in managed settings (`thoth-deploy-fleet`).
