---
name: thoth-debug-endpoint
description: "Diagnose a managed endpoint where Thoth or the Claude Code hook is not working: every tool call blocked, 'Thoth is not configured for this session', 'could not authenticate', 'this machine has no agent key for the hook', 'this machine's Thoth key was not accepted', a self-protection refusal, a call allowed in observe while Thoth was unreachable, enforcer_transport_error, an extension attribute or verify script reporting untrusted, hook-failed, key-expiring, key-expired or key-rejected, thoth hook doctor failures and its reachability check, the shared trial runtime mode and its refusals, endpoint_not_registered, a machine with only the hook, fleet enrolment, managed versus user settings, key expiry, clock skew, drift after a Privileges session, or finding the decision behind a refusal. Gives a symptom-to-cause tree driven by real commands. Use when an administrator says a Mac or Linux machine is blocked, ungoverned, unhealthy or failing a compliance check after a Thoth rollout."
license: Apache-2.0
metadata:
  author: Aten Security
  docs: https://docs.atensecurity.com/docs/deployments/fleet-install
---

# Debug a Thoth endpoint

Work from evidence: run a command, read its output, name the cause. Tell the administrator what you could not
check. Rollout and design questions belong to `thoth-deploy-fleet`; a refusal from a policy belongs to
`thoth-troubleshoot`. This skill is for a machine that is blocked, ungoverned or failing a check.

## Safeguards

- **Never print or ask for a key**, and never `cat` a key file or a settings file that may hold one. Check modes
  and shape only (`ls -l`, `stat`, field names).
- Read-only first. Changing a machine, removing the hook, lifting a quarantine, rotating or revoking a key needs the
  person's explicit "go". Never edit a user's own `~/.claude/settings.json` or a managed settings file without it,
  and back it up first.
- Never "fix" a block by removing the hook, setting `disableAllHooks`, or adding a fail-open path.

## 1. Collect facts (no secrets)

```bash
thoth --version && thothctl --version        # the two must match
claude --version                             # the hook needs Claude Code 2.1.295 or later (onFailure)
uname -m; sw_vers -productVersion            # macOS: CPU and OS
ls -ld /usr/local/bin /usr/local/bin/thoth   # owner and mode of the binary's folder
```

Ask: which stack (customer-hosted or dedicated, or a shared or trial workspace), the tenant id and apex domain,
which MDM, and which user is affected.

## 2. The first block: what did the hook say?

Every block is exit code 2 with a reason on stderr. Match the text.

| The hook said | Cause | Check and fix |
| --- | --- | --- |
| `Thoth is not configured for this session: set THOTH_TENANT_ID and THOTH_USER_ID (an email address)` | Tenant id or user id missing in Claude Code's environment. The hook reads both **only** from its environment or `--tenant-id` and `--user-id`. | Tenant id comes from managed settings `env`; the email from the user's `~/.claude/settings.json` `env`. Check the keys exist (`python3 -c "import json;print(json.load(open('FILE')).get('env',{}).keys())"`), never the values of a key file. From thoth 0.4.12, `thoth hook doctor` reports a `THOTH_USER_ID` that is not an email address; earlier versions pass it although every call is blocked. |
| `Thoth hook: this machine has no agent key for the hook ...` (thoth 0.4.6 or later), or `Thoth could not authenticate (missing runtime credential ...)` (0.4.5 or earlier) | No usable credential. From 0.4.6 the hook sends only the agent's key (`THOTH_API_KEY`, `THOTH_API_KEY_FILE`, `~/.thoth/proxy_api_key.json`), never a saved sign-in, unless installed with `--credential session`. `A saved Thoth sign-in was found` means someone signed in here but the hook uses keys. | `thoth hook doctor` names the credential the next call uses. `ls -l ~/.thoth/proxy_api_key.json` (owner the user, `-rw-------`; folder `drwx------`). Missing: the delivery policy has not run or exited 40, 41 or 43. Expired or revoked key: section 6. Never switch to `--credential session` to get past this; see `references/credentials-and-outages.md`. |
| `Thoth refused this command: ... (Rule: ...)` | The hook's self-protection (thoth 0.4.6 names the program, what matched and the rule). | Expected, not tunable. Never rewrite a command to slip past it. `references/credentials-and-outages.md`. |
| `Thoth could not be reached, so <tool> was allowed because this agent is in observe mode; ...` (thoth 0.4.6 or later; the tool **ran**) | The enforcer was unreachable and the machine kept a decision signed by Thoth, under 12 hours old, saying the agent is in observe. | Expected. Fix reachability (section 3). Enforce and containment still block. Never put an agent in observe to get past an outage. `references/credentials-and-outages.md`. |
| `this machine's Thoth key was not accepted (it may have expired or been revoked), so the call was not run ...`, or `this machine's Thoth key was not accepted for this call ...` (thoth 0.4.4 or later; with a sign-in the text says `Thoth sign-in`) | Thoth refused the credential. The first message is the same for an expired, a revoked and an unknown key, because Thoth answers all three alike; the hook adds the expiry date only when the date was delivered with the key. "For this call" means the key was not accepted for this agent or workspace, or that a firewall in front of Thoth answered 403 because of what the call contains (thoth 0.4.12 or later says so): if other calls with the same key work, suspect the firewall, not the key. The decision is recorded with the reason `enforcer_credential_rejected` (401) or `enforcer_credential_not_authorized` (403). Thoth 0.4.3 or earlier shows the same fault as `Thoth could not get a decision from the enforcer (enforcer_http_error)`. | Section 6. Every call stays blocked until an admin delivers a new key (or the person signs in again). Nothing lets the call through, and do not look for a way to. |
| `Thoth could not get a decision from the enforcer (enforcer_transport_error)` | The hook could not reach, or could not trust, the decision service. | Section 3. Do this before suspecting the key. |
| `shared runtime not allowed: ...` (thoth 0.4.2 or later, hook installed with `--runtime shared`) | The machine may not use the shared runtime: a trust bundle for the tenant is on it (a customer stack's machine), the file where a bundle would be cannot be read, the administrator's `hook-policy.json` does not allow the default domain, or the tenant id is not one DNS label. | Section 3A. Do not delete a trust bundle to make this go away: it means the machine belongs to a customer stack, so install the hook without `--runtime shared`. |
| One of the shared-runtime refusals in the table in section 3A (`this agent is not registered ...`, `your workspace's evaluation period has ended`, `the shared runtime has no active evaluation workspace`, `governed actions are paused for a billing reason`, `the API key does not cover this agent`) | The shared runtime answered and refused the call. Not a network fault. | Section 3A. |
| A policy reason, or a held-action message with a hold token | A real decision, not a fault. | `thoth-troubleshoot`; read it in section 7. |
| A refusal with reason `endpoint_not_registered` or `endpoint_state_invalid` (platform v0.6.53 or later) | The call used a key scoped to one endpoint and the workspace has no record of that endpoint, or the record's status is missing or unknown. | An admin checks the endpoint (`thothctl endpoints list`) and re-registers it or sets a valid status. Not a network fault. |
| A refusal that says the kill switch or a quarantine refused the call (platform v0.6.53 or later) | The workspace kill switch, the agent's quarantine, this endpoint's quarantine or the session's isolation. Each now says which and leaves a decision record. | Read the decision (section 7). Lifting needs a signed-in admin's go; a key cannot lift it. |
| `Authorization denied by runtime policy (identity_missing_fields)` | The call lacked part of its identity. Check `THOTH_USER_ID` is set (an email); a missing person still blocks an agent in observe. A missing scope alone no longer blocks or quarantines a new observe agent on platform v0.6.48 or later. | `thoth-troubleshoot`; lift a quarantine the old behaviour caused, then retry. |
| Reason `deny_secret_store_path` | The hook's fixed list of secret-store paths (for example `~/.ssh`, cloud credential files) was named by the call. | Expected. It is not tunable per tenant. |
| A request-too-large message (HTTP 413, or over 4 MiB) | The call was larger than the enforcer accepts. | Shorten the command; do not split it to evade a rule. |
| The tool **ran** although Thoth should have decided | The hook failed **open**, or is not installed for this session. | Claude Code older than 2.1.295, a hook entry without `"onFailure": "block"`, a session started with `--settings`, or `disableAllHooks`. Run `thoth hook doctor`. |
| Every call blocked on one Mac, after a policy file was added | A `hook-policy.json` that is not root-owned, is group- or world-writable, or is a symbolic link blocks every call. | `ls -l` it; it must be root-owned and not writable by others. |

## 3. `enforcer_transport_error` with a correct key

**Thoth 0.4.2 or later: ask the hook itself.** `thoth hook doctor` checks that the hook can reach its enforcer, and
`thoth hook install claude-code` runs the same check before it writes anything. Neither reads or sends a credential;
each resolves the name and completes a TLS handshake. Run `thoth hook doctor` in the project, or wherever Claude Code
runs, with `THOTH_TENANT_ID` set (or present in the `env` block of the settings file that holds the hook, which is where
the enterprise kit puts it). Read the lines it prints:

| Doctor says | Meaning | Next step |
| --- | --- | --- |
| `runtime: dedicated (default)` or `runtime: shared` | Which runtime the installed hook uses (`--runtime` in its `args`). `runtime: not usable (see the PROBLEM above)` means the flag is duplicated, has no value or is not `shared` or `dedicated`: the hook refuses every call. | Reinstall with the runtime you mean (see `thoth-deploy-fleet`, section 1). |
| `enforcer reachable: <host> completed a TLS handshake (no credential was sent)` | A dedicated or customer-hosted hook can reach its enforcer name. | The cause is elsewhere: key, identity, pin or policy. Go on to the rest of this skill. |
| `shared runtime reachable: api.atensecurity.com completed a TLS handshake (no credential was sent)` | A shared-runtime hook can reach the shared host. | Check the refusal table in section 3A. |
| `PROBLEM: the enforcer host <host> does not resolve from this machine`, with advice | The hook would block every call. On the default apex the advice says the workspace may be on the shared trial or self-serve runtime, and points to `--runtime shared`, the SDK or the MCP proxy. The MCP proxy reaches that runtime with its own `--runtime shared` from thoth 0.4.5 (`thoth-mcp-proxy`); with 0.4.4 or earlier, use the hook's `--runtime shared` or an SDK there. On a customer apex it says the zone is private DNS: check the VPN or resolver and that `THOTH_TENANT_ID` is the tenant's DNS label. | Follow the advice that matches the stack. Do not edit the apex or tenant to make a name resolve. |
| `PROBLEM: <host> resolves but cannot be reached (...)` | DNS works but the TLS handshake failed or did not verify. The hook uses no proxy. | Firewall, VPN, TLS inspection or a filtering resolver. Check the network path to that host. |
| `PROBLEM: the shared runtime host api.atensecurity.com does not resolve ...` | A shared-runtime hook cannot resolve the shared host. | DNS, a VPN, or a resolver that blocks `atensecurity.com`. |
| `note: THOTH_TENANT_ID is not set in this shell or in this file's env block ...` | Nothing was checked. | Set the tenant id where you run it, or fix the `env` block. |
| A `key:` line (thoth 0.4.4 or later): `key: expires on <date> ...`, `key: WARNING: this machine's key expires in ...`, `key: PROBLEM: this machine's key expired on ...`, `key: PROBLEM: Thoth did not accept this machine's key when the hook last asked ...`, or `key: no expiry date is recorded ...` | What this machine has recorded about its key. The doctor sends no credential, so it cannot confirm that a key Thoth has not yet refused is still good; a key delivered without its expiry date reads "no expiry date is recorded" until Thoth warns or refuses. | WARNING (14 days or fewer) still passes: replace the key soon. PROBLEM fails the doctor (exit 1): section 6. From thoth 0.4.5 the line also reads `THOTH_API_KEY_EXPIRES_AT`, as `thoth health` does, and both say when it is set but not a date and time with a time zone (such as `2027-03-10T00:00:00Z`); such a value is not used (`thoth health --json`: `expires_at_env_unreadable`). |
| thoth 0.4.6 or later: opening expiry warnings (no next key in the bundle; bundle, key and enrolment key expiring within 7 days of each other), the credential the next call will use, and the bundle's decision receipt key fingerprint | What will stop the machine on a known date, which credential the hook sends, and whether an observe agent can keep working during an outage. | Warnings only; the exit code is unchanged. Read `references/credentials-and-outages.md`. |
| An `enrolment:` line (thoth 0.4.5 or later): `enrolled <date> in fleet <id>`, `not enrolled`, or `failed: <code>`, with the machine's `endpoint id:` | Whether this machine has listed itself in the endpoint inventory with a fleet enrolment key (section 6A and `references/hook-only-and-enrolment.md`). `thoth health` reports the same under `registration`. | Information only: it never fails the doctor and never changes a decision. `not enrolled` or `failed` means the machine is not listed, not that it is ungoverned. |

`thoth hook doctor` exits **1** when it prints any `PROBLEM` line (from 0.4.4 that includes an expired or refused
key, where 0.4.3 exited 0) and 0 otherwise, so a script or a compliance check can rely on it. `thoth hook install claude-code` **refuses with exit 1 and writes nothing** when the host does not
resolve (`not installing the hook: a hook that cannot reach its enforcer blocks every tool call, which is worse than
none`); if the name resolves but the handshake fails it writes the hook and warns. With `--print` it only warns. A real
tool call that fails with `enforcer_transport_error` ends with "Run `thoth hook doctor` ...".

**`--skip-reachability-check`** (on `install`) writes the hook anyway. Use it only when the machine genuinely cannot
reach the host *yet* and will before anyone uses Claude Code: an image being built, or a laptop provisioned off the
customer's network. Run `thoth hook doctor` afterwards. **Do not use it** to get past a name that does not resolve on a
machine that is in use, to hide a wrong tenant id or apex, or because install "refused": the refusal is the hook
telling you every tool call would block. Ask the person before suggesting it.

**Thoth 0.4.1 or earlier (no doctor check), and as a fallback:** test the name by hand: `dig +short
enforce.<tenant>.<apex>`.

- **Empty on a shared or trial workspace**: expected; no such name exists there, and 0.4.1 or earlier cannot reach
  those workspaces. Use an SDK, the hook with `--runtime shared` (thoth 0.4.2 or later, section 3A), or the MCP proxy
  with `--runtime shared` (thoth 0.4.5 or later, `thoth-mcp-proxy`).
- **Empty on a customer-hosted stack**: it is private DNS. Check the VPN or resolver the machine uses and ask the
  network team whether the zone is delegated to that resolver.
- **Resolves, still fails**: `thoth hook verify-endpoint --tenant-id <tenant> --apex-domain <apex> --trust-bundle
  <PATH>` connects **without sending a credential** and says whether the endpoint's key matches your trust bundle.
  A pin mismatch aborts the TLS handshake and the message names the key problem, not "unreachable". A custom apex
  needs the Aten-signed bundle for that tenant; a missing, expired or wrong-tenant bundle blocks every call. Check a
  new bundle with `thoth hook trust-bundle verify-live <FILE>` (thoth 0.4.6) before it is distributed.
- **Timeout**: the hook waits `THOTH_HOOK_TIMEOUT_MS` (default 4000, at most 8000). A slow link can exceed it.

## 3A. The shared runtime (thoth 0.4.2 or later)

A hook installed with `thoth hook install claude-code --runtime shared` asks `https://api.atensecurity.com` (fixed,
no fallback) and is for a workspace on the shared trial or self-serve runtime. `doctor` reports `runtime: shared` and
whether this machine may use it. A refusal from the runtime blocks the call (exit 2) with fixed wording: **register the
agent first**, the evaluation period has ended, no active evaluation workspace for the tenant (often a dedicated stack
installed with `--runtime shared` by mistake), governed actions paused for a billing reason, or the API key does not
cover this agent. `shared runtime not allowed: ...` means a customer trust bundle, an unreadable bundle file, an
admin policy that closes the default domain, or a tenant that is not one DNS label. No device identity is sent, so
per-device quarantine does not apply. Load `references/shared-runtime.md` for the full table of messages, reason codes,
causes and fixes. It has not been run by Aten against a live shared workspace as of this skill's release; say so.

## 4. The verify script and extension attribute

`thoth-verify.sh --min-version <X.Y.Z> --expect-hook --user <name>` (from Aten's enterprise deployment kit) prints
one line and an exit code. The Jamf extension attribute reports the same as `state=`.

| Exit | `state=` | Meaning and next step |
| --- | --- | --- |
| 0 | `ok` | Binaries found, same version, `thoth health --json` healthy, and with `--expect-hook` the doctor passes |
| 10 / 11 | `not-installed` | `thoth` or `thothctl` missing or not executable: the install policy has not run |
| 12 | `version-unreadable` | Versions unreadable, mismatched between the two binaries, or below `--min-version` |
| 13 | `unhealthy` | `thoth health --json` failed or `healthy` is false; run `thoth doctor --json` |
| 14 | `hook-failed` | `thoth hook doctor` did not pass. Expected on a Mac with no Claude Code: the doctor runs `claude --version` |
| 15 | `untrusted` | A binary, or a folder above it, is not root-owned or is writable by group or others |
| 16 / 17 / 18 | `key-expiring` / `key-expired` / `key-rejected` | The kit that accompanies thoth 0.4.4. 16: the key still works and expires within 14 days (`--key-warn-days`); replace it soon, and decide how your MDM shows an exit code that is not 0. 17: the expiry date delivered with the key has passed. 18: Thoth refused the key at that user's hook's last call (expired or revoked; needs thoth 0.4.4 on the machine, and `--user`). For 17 and 18 every tool call is blocked until the key is replaced: section 6. The line also carries `key=ok|expiring|expired|rejected|unknown`; `unknown` means no expiry date came with the key, and it verifies as before. With thoth 0.4.3 and the earlier kit a machine whose key has expired reads `ok` |
| 2 | | Usage error in the call |

**Exit 15 on an Intel Mac with Homebrew is expected.** Homebrew makes `/usr/local/bin` owned by the user with mode
775, so the check says `/usr/local/bin is writable by group or others (mode 775)`. The rule is intentional: a
security hook should not run from a folder a non-administrator can alter. Do not `chmod` that folder on someone's
machine without their agreement (it is how Homebrew works). Options for the administrator: leave it flagged for those
Macs, install into a root-owned folder, or exclude them from the pilot. Apple silicon Homebrew lives in
`/opt/homebrew` and is not affected.

Other extension-attribute fields: `managed=ok|drift|none` (the managed settings file still has the checksum the
configure script recorded) and `creds=ok|missing|drift|no-user` (the console user's key file is mode 600 and
`settings.json` names `THOTH_USER_ID`). **`drift` after a Privileges session is the control working:** the user
could edit root-owned files while elevated, and the daily configure and delivery policies restore them. Look at
who and when; do not treat it as a fault.

### Linux installer (`install-thoth-linux.sh`)

macOS is the main target. For the supported distributions and the installer's exit codes (60, 61, 62, 3, and the
`glibc >= 2.34` refusal), load `references/linux-installer.md`. Do not promise other distributions.

## 5. `thoth hook doctor` and settings sources

`thoth hook doctor [--project-dir DIR]` reads the project, local and user settings and the managed settings file
(at the location Claude Code documents; this is not verified for every OS) and reports the effective matcher,
command, `onFailure`, `disableAllHooks`, the resolved binary and its version. It **cannot see** a session started
with `--settings` or other session overrides, and it needs Claude Code installed. A Mac configured through a
configuration profile reads `hook=failed`: use the file route (one managed source per machine).

- `thoth hook install claude-code --print` shows what would be written. The `command` is this binary's absolute
  path: under Homebrew that is a `Cellar` path that does not exist on other machines. MDM uses
  `/usr/local/bin/thoth` (the kit's configure script), or `--bare-command`. The binary's own file must be named `thoth`: from 0.4.12 install stops otherwise, also for a link named `thoth` to a file with another name.
- **A user-level `env` value reaches the hook.** Tested on Claude Code 2.1.323 on 4 December 2026: a value in
  `~/.claude/settings.json` `env`, in a project `env` and in a `--settings` file were all visible to a hook command.
  State the version when you quote this, and re-test on an older or newer Claude Code. To test safely, copy the
  user's `settings.json` aside and record its checksum, add one `env` key and a hook that only writes its
  environment to a file, run `claude -p` in a throwaway folder, then restore the copy and confirm the checksum.
  Ask first; never leave the test hook behind.
- **A changed or removed `env` value and a running Claude Code.** Observed on Claude Code 2.1.323 on 5 December 2026,
  after the test above: a value added to `~/.claude/settings.json` `env` reached the running session's environment
  when the file reloaded, and was **still there after the file was restored**. Treat a removal or correction of
  `THOTH_USER_ID` (or the tenant id) as taking effect only after Claude Code restarts. Say "observed", name the
  version, and tell the person to restart Claude Code after a change to the identity or tenant value.
- Unmanaged hooks and `disableAllHooks` are detected by the doctor, not prevented.

## 6. Keys, expiry and clocks

- A key has an expiry (default 90 days, a year at most) and cannot be extended. `thothctl api-keys list` shows each key's scope, `status` and `expires_at`; thothctl 0.4.4 or later adds `days_left` and marks a key with 14 days or fewer (a script must pass `--json`: the plain output is now a readable block, not JSON). On platform v0.6.51 or later an admin's list also says who created each key (`created_by`, `created_by_kind`).
  An expired, revoked or unknown key is refused with 401, and a key that does not cover the agent with 403. Thoth 0.4.4 or later names the key in the block message (section 2); 0.4.3 or earlier says "could not get a decision from the enforcer", not "could not authenticate", which means no credential was found. A key must carry
  `--permission execute`; an `--agent-id` key only works for its own agent id. These checks are covered by automated tests; Aten has not yet run them on a Mac enrolled in an MDM with a real expired key, so say so.
- To rotate: create the new key, ship a key package with a higher version (and its `--expires-at`), let install and delivery copy it, then
  `thothctl api-keys revoke` the old one. If `thothctl api-keys create` fails after the request was sent (a timeout,
  a closed connection, a server error), thothctl 0.4.5 or later says a key may have been created: find it with
  `thothctl api-keys list` and revoke it before running the command again. The command never retries by itself. If a leak is suspected, revoke first. A person with a second factor runs
  these; you prepare the commands.
- **Clock skew**: sign-in sessions and held-action approvals check expiry and sign-in time against the machine's
  clock (tokens last about five minutes). A drifting clock looks like a policy error. Check `date -u` against a
  trusted source and that NTP is running.
- The hook never renews a sign-in, so per-user sign-in on a customer-hosted keyless stack would block at expiry. That
  is why pilots use an agent key (`references/credentials-and-outages.md`).

## 6A. A machine with only the hook, and enrolment

Platform v0.6.53 or later decides a hook-only machine from its first call, in the agent's mode; contain one with no
endpoint record by quarantining its agent or revoking its key. Enrolment (thoth 0.4.5): `references/hook-only-and-enrolment.md`.

## 7. Find the decision behind a refusal

```bash
thothctl decisions list --agent-id <AGENT_ID> --outcome blocked --since <RFC3339> --limit 25
thothctl decisions list --agent-id <AGENT_ID> --tool <exact tool name> --limit 25
thothctl approvals get --approval-id <ID>   # a held action: why it was held and its status
```

From an AI client on the configuration MCP server: `list_decisions` (same filters) and `explain_decision` for the
server's recorded explanation. Quote it; do not reconstruct one. Refusals recorded while the action still ran mean
the agent is in **observe**; `thothctl agents mode get --agent-id <AGENT_ID>` shows it. A person with a second
factor changes it. To stop one session: `thothctl investigate isolate --session-id <ID>`; release it with `thothctl investigate release --session-id <ID>`.

An agent's call count (`list_agents`, `get_agent`) can read 0, or its last-seen time stay old, for a hook agent on
thoth 0.4.2, because a 0.4.2 hook records no events. Trust `list_decisions` and `get_observe_summary`: a new agent in
observe shows every call as would-have-held until its tools are confirmed (`thoth-troubleshoot`).

## 8. Escalate with a clean report

Send: `thoth --version`, `claude --version`, OS and CPU, the exact hook message, the verify exit code and the extension attribute line (with its `key=` field), the output of `thoth hook doctor` with its `key:` line (on 0.4.1 or earlier, `dig +short enforce.<tenant>.<apex>`), and the decision's correlation ID.
Remove keys, hold tokens, email addresses and tool arguments first. Contact support@atensecurity.com or the shared
support channel.
