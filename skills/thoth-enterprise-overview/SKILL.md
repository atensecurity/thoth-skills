---
name: thoth-enterprise-overview
description: "Orient a platform or security engineer who is onboarding their organization to a Thoth Enterprise deployment: what a dedicated deployment is, what to have ready, the order of the work, the safeguards to keep, and where each step is covered. The detailed onboarding pack for a deployment comes from Aten with the enterprise deployment kit; this skill holds no deployment internals. Use when someone asks how Enterprise onboarding works, what to prepare before it starts, which Thoth skill covers which part, or what to send Aten and what never to send."
license: Apache-2.0
metadata:
  author: Aten Security
  docs: https://docs.atensecurity.com/docs/deployments
---

# Thoth Enterprise overview: orientation before onboarding

This skill is a map, not the procedure. The steps that stand up an Enterprise deployment are in the onboarding
pack Aten delivers with the enterprise deployment kit. If that pack is not installed here, say so and ask the
person to get it from Aten. Do not improvise deployment steps, and do not guess a host, an identifier or a value.

## Safeguards (always)

- **Verify before you run.** Check a release's signatures and checksums before anything reaches a device or an
  account. If a check fails, stop and ask the person. Do not retry with the check removed.
- **You never see a secret.** Never ask for, print, paste or log an API key, a token or a private key. Keys are
  read from environment variables or the person's secret manager, and a new key goes into a file only its owner
  can read.
- **Changes are reviewed first.** Configuration goes through a Terraform plan, a Pulumi preview or a
  server-generated preview. A commit made while signed in is approved by the person in the browser; you cannot
  approve for them.
- **Fleet-wide, destructive or enforcement-changing steps need the person's explicit "go".**
- **Enforcement stays fail-closed.** Never add a path that runs a tool without a Thoth decision.

## What an Enterprise deployment is

- Enterprise tenants run on a dedicated deployment with its own hosts: configuration at
  `https://grid.<tenant>.<apex domain>` and decisions at the deployment's `enforce.` host. Use a host only when
  your administrator has confirmed it for your environment.
- A customer-hosted deployment publishes those names in the customer's private DNS, so a machine must be on the
  customer's network (VPN or private resolver) to reach them.
- A custom apex domain needs a trust bundle that Aten signs for your tenant, which you receive from Aten. Without
  a valid bundle the Claude Code hook blocks every call.

## What to have ready

1. The onboarding pack and the deployment kit from Aten, each checked against a value Aten sent separately. To
   install them with checks and start the pack: https://docs.atensecurity.com/docs/deployments/enterprise-onboarding
2. An organization administrator who can sign in, and a second person to approve held actions.
3. A plan for keys: an organization key with read and write, apart from each agent's execute-only key.
4. A network path from employee machines to the deployment's `enforce.` host.
5. Your device-management tool and one pilot machine.

## The order of the work, and where each part lives

| Part | Covered by |
|---|---|
| Stand up the deployment and connect sign-in | The onboarding pack from Aten (the skill `thoth-enterprise-onboarding`, installed from the kit) |
| Upgrade the deployment to a new release, change a setting, or roll back | The onboarding pack from Aten |
| Configure Thoth as code (Terraform, Pulumi, `thothctl`, the configuration MCP server) | `thoth-configure` |
| Put the Claude Code hook on managed machines with the deployment kit, one machine first | `thoth-deploy-fleet` |
| List machines in your endpoint inventory with a fleet enrolment key (`thoth` 0.4.5 or later), and contain a machine that runs only the hook | `thoth-deploy-fleet` |
| A machine that is blocked or failing a check | `thoth-debug-endpoint` |
| Profiles, tool declarations, rules, observe before enforce | `thoth-policies` |
| An unexpected decision or refusal | `thoth-troubleshoot` |

Checks that send no credential: `thoth hook doctor` (the trust bundle and whether the enforcer host can be
reached) and `thoth hook verify-endpoint` (whether the endpoint's key matches your bundle).

Start every agent in **observe**: it is never blocked, held or modified, and Thoth records what enforcing would
have done. Read `thothctl agents observe-summary --agent-id <AGENT_ID>` before an administrator decides to enforce.

On a deployment with no Slack workspace, a held action is approved by a person on the approver list, set by a
signed-in organization administrator (`thothctl approvals approvers`). Until a list is set nobody can approve,
and a hold ends blocked when it times out. The person behind a hold (who it was raised for, who was signed in,
the agent's owner, the creator of the key that raised it) never approves it. An external approval provider decides
only when it is on the approver list's `providers`.

## Keys expire: plan for it

- A key has an expiry, cannot be extended and can be revoked. After either, the hook blocks every call with
  `this machine's Thoth key was not accepted` until a new key is delivered. That is not a policy decision.
- See it coming: `thothctl api-keys list` shows each key's `expires_at` and days left, and `thoth hook doctor`
  prints a `key:` line (0.4.4 or later). Deliver a key with its expiry date so machines can warn beforehand;
  `thoth-deploy-fleet` and `thoth-debug-endpoint` have the steps and the fleet statuses.
- From platform v0.6.51 the key list says who created each key, by user ID or key ID.
- A key can tighten settings but never loosen them: lifting a quarantine, moving an agent toward observe,
  lowering an endpoint's mode and turning off an active policy rule need a signed-in administrator. See
  `thoth-configure`.

## What to send Aten, and what never to send

- **Send:** output that carries no credential (such as `thoth hook doctor`), versions and the exact error text.
- **Never send:** an API key, a token, a password, a private key or a key file's contents. If one was sent by
  mistake, revoke it first (`thothctl api-keys revoke`), then replace it.
- **Support:** support@atensecurity.com.
