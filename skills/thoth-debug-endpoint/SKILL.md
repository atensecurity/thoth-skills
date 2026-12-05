---
name: thoth-debug-endpoint
description: "Diagnose a managed endpoint where Thoth or the Claude Code hook is not working: every tool call blocked, 'Thoth is not configured for this session', 'could not authenticate', enforcer_transport_error, an extension attribute or verify script reporting untrusted or hook-failed, thoth hook doctor failures, managed versus user settings, key expiry, clock skew, drift after a Privileges session, or finding the decision behind a refusal. Gives a symptom-to-cause tree driven by real commands. Use when an administrator says a Mac or Linux machine is blocked, ungoverned, unhealthy or failing a compliance check after a Thoth rollout."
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
| `Thoth is not configured for this session: set THOTH_TENANT_ID and THOTH_USER_ID (an email address)` | Tenant id or user id missing in Claude Code's environment. The hook reads both **only** from its environment or `--tenant-id` and `--user-id`. | Tenant id comes from managed settings `env`; the email from the user's `~/.claude/settings.json` `env`. Check the keys exist (`python3 -c "import json;print(json.load(open('FILE')).get('env',{}).keys())"`), never the values of a key file. |
| `Thoth could not authenticate (missing runtime credential ...)` | No usable credential. Order: session token (`THOTH_AUTH_TOKEN_FILE` or the default session file), then `THOTH_API_KEY`, `THOTH_API_KEY_FILE`, `~/.thoth/proxy_api_key.json`. | `ls -l ~/.thoth/proxy_api_key.json` (owner the user, `-rw-------`; folder `drwx------`). Missing: the delivery policy has not run or exited 40, 41 or 43. Expired or revoked key: section 6. |
| `Thoth could not get a decision from the enforcer (enforcer_transport_error)` | The hook could not reach, or could not trust, the decision service. | Section 3. Do this before suspecting the key. |
| A policy reason, or a held-action message with a hold token | A real decision, not a fault. | `thoth-troubleshoot`; read it in section 7. |
| Reason `deny_secret_store_path` | The hook's fixed list of secret-store paths (for example `~/.ssh`, cloud credential files) was named by the call. | Expected. It is not tunable per tenant. |
| A request-too-large message (HTTP 413, or over 4 MiB) | The call was larger than the enforcer accepts. | Shorten the command; do not split it to evade a rule. |
| The tool **ran** although Thoth should have decided | The hook failed **open**, or is not installed for this session. | Claude Code older than 2.1.295, a hook entry without `"onFailure": "block"`, a session started with `--settings`, or `disableAllHooks`. Run `thoth hook doctor`. |
| Every call blocked on one Mac, after a policy file was added | A `hook-policy.json` that is not root-owned, is group- or world-writable, or is a symbolic link blocks every call. | `ls -l` it; it must be root-owned and not writable by others. |

## 3. `enforcer_transport_error` with a correct key

The hook asks `https://enforce.<tenant>.<apex domain>` and cannot be pointed elsewhere (`THOTH_ENFORCER_URL` is
ignored). Test the name first:

```bash
dig +short enforce.<tenant>.<apex>
```

- **Empty on a shared or trial workspace**: expected. No such name exists there, and the hook cannot reach those
  workspaces at all. The hook works only against a customer-hosted or dedicated stack. Decisions for a trial go
  through an SDK or the MCP proxy (`thoth-deploy-fleet`, `references/governing-agents.md`). Say this plainly; do not
  keep debugging the key.
- **Empty on a customer-hosted stack**: it is private DNS. Check the VPN or resolver the machine uses and ask the
  network team whether the zone is delegated to that resolver.
- **Resolves, still fails**: `thoth hook verify-endpoint --tenant-id <tenant> --apex-domain <apex> --trust-bundle
  <PATH>` connects **without sending a credential** and says whether the endpoint's key matches your trust bundle.
  A pin mismatch aborts the TLS handshake and the message names the key problem, not "unreachable". A custom apex
  needs the Aten-signed bundle for that tenant; a missing, expired or wrong-tenant bundle blocks every call.
- **Timeout**: the hook waits `THOTH_HOOK_TIMEOUT_MS` (default 4000, at most 8000). A slow link can exceed it.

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

macOS is the main target; Amazon Linux 2023 is the first Linux host to expect (x86_64 and arm64; only the x86_64 install
was tested, by hand with the installer, and it is not yet in Aten's automated verification matrix). Debian 12, Ubuntu
22.04 and 24.04 and Rocky 9 are supported. Amazon Linux 2 (glibc 2.26) and RHEL, Rocky and Alma 8 are not: the x86_64
packages declare `glibc >= 2.34`. Do not promise other distributions.

| The installer said | Cause | Fix |
| --- | --- | --- |
| Exit 62, "could not import the key into a temporary keyring", on Amazon Linux 2023 | An old copy of the installer treated gpg's harmless import warning ("update your preferences ... algorithm mismatch", gpg exit 2) as a failure. | Get the current installer from Aten and rerun. The current one ignores the import status and checks the exported key itself, so a wrong or extra key is still refused. |
| Exit 62, "could not download ..." or "gpg is needed" | No route to `packages.atensecurity.com`, or `gpg` is not installed. | Fix the network path (proxy, firewall), or install `gpg` (`gnupg2` on dnf hosts), and rerun. |
| Exit 60, "the downloaded key is refused" | The key file does not hold exactly one public primary key with the pinned fingerprint. | Stop. Do not install the key by hand. Check the base URL, then ask Aten; compare against the fingerprint you confirmed out of band. |
| Exit 61 | Neither `apt` nor `dnf`/`yum` was found. | Use a supported distribution, or install the signed release binaries. |
| Exit 3 | Not run as root. | Rerun as root (`sudo`). |
| The package manager says it needs `glibc >= 2.34` or `libc6 (>= 2.34)` | An x86_64 host on Amazon Linux 2 or an EL8 distribution. | Not supported. Use a supported distribution; do not force the install. |

## 5. `thoth hook doctor` and settings sources

`thoth hook doctor [--project-dir DIR]` reads the project, local and user settings and the managed settings file
(at the location Claude Code documents; this is not verified for every OS) and reports the effective matcher,
command, `onFailure`, `disableAllHooks`, the resolved binary and its version. It **cannot see** a session started
with `--settings` or other session overrides, and it needs Claude Code installed. A Mac configured through a
configuration profile reads `hook=failed`: use the file route (one managed source per machine).

- `thoth hook install claude-code --print` shows what would be written. The `command` is this binary's absolute
  path: under Homebrew that is a `Cellar` path that does not exist on other machines. MDM uses
  `/usr/local/bin/thoth` (the kit's configure script), or `--bare-command`.
- **A user-level `env` value reaches the hook.** Tested on Claude Code 2.1.323 on 4 December 2026: a value in
  `~/.claude/settings.json` `env`, in a project `env` and in a `--settings` file were all visible to a hook command.
  State the version when you quote this, and re-test on an older or newer Claude Code. To test safely, copy the
  user's `settings.json` aside and record its checksum, add one `env` key and a hook that only writes its
  environment to a file, run `claude -p` in a throwaway folder, then restore the copy and confirm the checksum.
  Ask first; never leave the test hook behind.
- Unmanaged hooks and `disableAllHooks` are detected by the doctor, not prevented.

## 6. Keys, expiry and clocks

- A key has an expiry (default 90 days; pilots use short ones). `thothctl api-keys list` shows keys and their scope.
  Expired, revoked or out-of-scope keys give 401 or 403 and "could not authenticate". A key must carry
  `--permission execute`; an `--agent-id` key only works for its own agent id.
- To rotate: create the new key, ship a key package with a higher version, let install and delivery copy it, then
  `thothctl api-keys revoke` the old one. If a leak is suspected, revoke first. A person with a second factor runs
  these; you prepare the commands.
- **Clock skew**: sign-in sessions and held-action approvals check expiry and sign-in time against the machine's
  clock (tokens last about five minutes). A drifting clock looks like a policy error. Check `date -u` against a
  trusted source and that NTP is running.
- Per-user sign-in (`thoth auth login`) sessions on a customer-hosted keyless stack are not refreshed; the hook blocks
  at expiry. That is the reason pilots use an agent key.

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

## 8. Escalate with a clean report

Send: `thoth --version`, `claude --version`, OS and CPU, the exact hook message, the verify exit code and the
extension attribute line, the output of `dig +short enforce.<tenant>.<apex>`, and the decision's correlation ID.
Remove keys, hold tokens, email addresses and tool arguments first. Contact support@atensecurity.com or the shared
support channel.
