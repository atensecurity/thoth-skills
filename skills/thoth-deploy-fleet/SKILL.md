---
name: thoth-deploy-fleet
description: "Roll Thoth out to managed employee endpoints and run the rollout safely: choose the runtime the Claude Code hook talks to and check it can be reached, choose the credential path, deploy thoth and thothctl with Jamf Pro (macOS first), Intune, Santa, Windows or Linux tooling, put the hook in managed settings, run a pilot ring, learn a behavioural baseline, move from observe to enforce, and roll back. Also states plainly which agents Thoth can and cannot govern on an endpoint today. Use when an administrator or security lead is deploying Thoth to employee machines, asks how to get Claude Code governed across a fleet, asks which agents Thoth covers or cannot see, or asks how to pilot, widen or roll back a rollout."
license: Apache-2.0
metadata:
  author: Aten Security
  docs: https://docs.atensecurity.com/docs/deployments/fleet-install
---

# Roll Thoth out to a fleet

You are guiding an administrator through a real rollout. Be direct about what is proven. The MDM steps here come
from the published release artifacts and Aten's enterprise deployment kit (scripts for Jamf Pro, Intune, Santa,
Windows and Linux that Aten supplies for a rollout; it is not a public download). **They have not been run in a
customer MDM tenant.** Say so, and start with one machine.

## Safeguards (always)

- **Never ask for, print, paste or log an API key.** Create keys only into a file with mode 0600 and point tools at
  the file. Never put a key in an MDM script parameter (parameters show in process lists, policy logs and the MDM
  API), a ticket, chat or a repository.
- Every change to Thoth itself is a preview first. A signed-in admin confirms commits in the browser with a second
  factor; you cannot confirm for them.
- **Fleet-wide, destructive or enforcement-changing steps need the person's explicit "go"**: widening a pilot ring,
  `agents mode set --mode enforce`, `kill-switch`, `api-keys revoke`, removing managed settings.
- Never switch an agent to enforce yourself, and never accept a baseline report yourself. Both are decisions for a
  person with a second factor.
- Keep enforcement fail-closed. Never add a path that runs a tool when Thoth cannot be reached; the hook's own
  observe-only allowance during an outage (thoth 0.4.6) is built in. Never put an agent in observe to ride one out.

## 1. Gate: which runtime does the hook talk to, and can it reach it?

Read `references/governing-agents.md` first. From thoth 0.4.2 the hook has two runtimes; on 0.4.1 or earlier only the
first exists.

| | **Dedicated or customer-hosted** (the default) | **Shared trial and self-serve** (`--runtime shared`, thoth 0.4.2 or later) |
| --- | --- | --- |
| Where the hook asks | `https://enforce.<tenant>.<apex domain>`. That name exists only for a customer-hosted or dedicated stack (a customer-hosted stack publishes it in private DNS). | `https://api.atensecurity.com`, a fixed host compiled into the binary. Nothing can change it, and there is no fallback to the other runtime. |
| Trust | A custom apex needs the Aten-signed trust bundle for the tenant; without it every call blocks. | None. Refused with `--apex-domain` or `--trust-bundle`, on a machine that holds a trust bundle for the tenant (it belongs to a customer stack), and when the administrator's `hook-policy.json` does not allow the default domain. |
| Agent | Registered in that stack. | **Register the agent first** (dashboard Setup or Agents, or the MCP `preview_agent_registration`). The hook's agent id is `claude-code` unless `--agent-id` says otherwise. The same applies to every self-serve workspace. |
| Device identity | Sent, so per-device quarantine applies where endpoints are registered. On platform v0.6.53 or later a machine with no endpoint record is decided under the agent's key from its first call, in the agent's mode; contain it by quarantining the agent or revoking its key. With thoth 0.4.5 a machine can list itself with a fleet enrolment key (section 4). | **Not sent.** Per-device quarantine does not apply; agent quarantine, the workspace kill switch and session isolation do. |
| Managed rollout | The deployment kit (this skill, section 4). | The kit's `configure-claude-code.sh` does not write `--runtime shared`, so a managed-fleet rollout on a shared workspace is **not available** today. A person can run `thoth hook install claude-code --runtime shared` on their own machine (`thoth hook install --help` shows the settings scope), and agents can be governed through an SDK, or MCP servers through the proxy with `--runtime shared` (thoth 0.4.5 or later, `thoth-mcp-proxy`). |

Say plainly that the shared mode has been tested against the enforcer's request handling with mock servers and has
not been run end to end by Aten against a live shared workspace as of this skill's release.

1. Ask: which stack is this (customer-hosted or dedicated, or a shared or trial workspace), and what are the tenant id
   and apex domain?
2. **Check reachability from an employee-type machine before any rollout.**
   - **Thoth 0.4.2 or later:** with `THOTH_TENANT_ID` set, `thoth hook install claude-code --print` (add
     `--runtime shared` for a shared workspace) writes nothing and warns if the host the hook would use does not
     resolve. After the hook is installed, `thoth hook doctor` repeats the check and exits 1 on any problem. Neither
     sends a credential. A real `install` **refuses** when the name does not resolve; `--skip-reachability-check`
     overrides that and belongs only to a machine that will reach the host later (see `thoth-debug-endpoint`,
     section 3).
   - **Thoth 0.4.1 or earlier, and as a manual fallback:** `dig +short enforce.<tenant>.<apex>`.
     - Resolves: continue.
     - Empty: stop. The hook cannot reach a decision service from this machine (on a customer-hosted stack the name
       is private DNS, so check VPN or the resolver). A shared or trial workspace has no such name; on 0.4.1 or earlier,
       decisions go through an SDK (`thoth-govern-agent`).
3. A customer apex also needs the Aten-signed trust bundle for the tenant (from Aten). Without it the hook blocks
   every call. Check each bundle with `thoth hook trust-bundle verify-live` before distributing it, and read about the
   decision receipt key, in `references/kit-and-trust-bundle.md`.
4. Claude Code must be 2.1.295 or later and the hook entry must carry `"onFailure": "block"`. Older versions fail
   **open** when the hook crashes or times out. Check `claude --version` on a pilot Mac.

## 2. Intake: ask before you build

MDM (Jamf Pro, Intune, other) · OS and CPU (`uname -m`) · Claude Code version · thoth version (`thoth --version`; 0.4.2 or later for the reachability check and `--runtime shared`) · stack type (dedicated or customer-hosted, or shared) and tenant id · who is
the pilot (one admin machine first) · which credential path (next section) · is Homebrew on Intel Macs in scope
(see `thoth-debug-endpoint`, exit 15).

## 3. Choose the credential path before deploying anything

The hook **blocks every Claude Code tool call** on a machine that has no tenant id, no user identity or no
credential, even in observe mode. Deploying the hook before this is decided locks developers out.

| Path | Use when | Facts |
| --- | --- | --- |
| **Team agent key plus each person's own email as `THOTH_USER_ID`** | A trusted pilot now | One key bound to **one agent**, `--permission execute` only, with an expiry. The email is a label the user can edit, not proof of identity. The key file sits in the user's home, so the user's own processes (including anything Claude Code launches) can read it: say this to the pilot group. |
| Per-user sign-in (`thoth auth login`, SSO) | Not yet on a customer-hosted keyless stack | The hook uses a sign-in only when installed with `--credential session` (thoth 0.4.6 or later), and then never a key. It does not renew a sign-in, so on a keyless stack it would block at expiry. Planned, not available for laptops; `thothctl`'s own working session does not change this. |
| `THOTH_USER_ID` alone | Never | It names a user but is no credential. |

From thoth 0.4.6 the hook sends only the agent's key, never a saved sign-in (earlier versions decided as whoever had
signed in on the machine; see the reference). On the shared runtime the key must cover the registered agent (an agent-bound key, or a workspace key); a key bound to
another agent is refused with `the API key does not cover this agent`. Never use an `--organization` key for developers. Fleet- or endpoint-scoped keys need runtime context on each
request and have not been verified with the hook: use an agent-bound key. A **fleet enrolment key** (thoth 0.4.5 or
later, dedicated or customer-hosted only) is not a credential for decisions: it only lets a machine list itself in the
endpoint inventory, together with the agent key (section 4, step 2a). It is optional; decisions work without it.

Create the key (an admin, signed in with `thothctl auth login`, on their own machine). The agent must already
exist (an unregistered agent is refused with "agent does not exist"; register it first in the dashboard Setup):

```bash
umask 077; mkdir -p ~/.thoth-key
thothctl api-keys create --agent-id <AGENT_ID> --permission execute --ttl-seconds <SECONDS> \
  --name <NAME> --json > ~/.thoth-key/key.json
```

A signed-in admin may be asked for a recent second factor (`thothctl auth step-up`). Do not read or print the file.
Check only its shape: `python3 -c "import json;print(sorted(json.load(open('/path/key.json'))))"`.

## 4. Deploy, macOS with Jamf Pro (do on ONE Mac first)

Smart Groups and scopes start with the administrator's own Mac. Use the kit's `macos/jamf/PILOT_RUNBOOK.md` as the
detailed script; without Jamf or Intune, and for the warning that the managed hook covers **every account on the
Mac**, read `references/kit-and-trust-bundle.md`. The order is:

1. **Binaries**: the notarized `thoth-macos-universal.pkg` from the release. It installs root-owned `thoth` and
   `thothctl` in `/usr/local/bin` (mode 755). Verify the package once on an admin machine:
   `pkgutil --check-signature thoth-macos-universal.pkg` and `spctl --assess --type install --verbose=4 <pkg>`.
2. **Key package**: `make-team-key-pkg.sh --key-file <FILE> --output team-key.pkg --version 1.0` installs one
   root-only file, `/Library/Application Support/Thoth/team-key`. The package contains the key; guard it like the
   key and delete the local file after uploading. With thoth 0.4.4 and the kit that accompanies it, add
   `--expires-at <DATE>` (the `expires_at` that `thothctl api-keys create` printed, for example
   `2027-03-10T00:00:00Z`): the date is not a secret, it is delivered beside the key, and each Mac can then report
   that its key is about to expire. It is optional; without it a Mac reads `key=unknown` and verifies as before.
2a. **Optional: the fleet enrolment key** (thoth 0.4.5 and the kit that accompanies it), so each Mac lists itself in
   the endpoint inventory. Create a fleet for the pilot, then, signed in, `thothctl api-keys create --fleet-id
   <FLEET_ID> --permission enroll --ttl-seconds <SECONDS> --name <NAME> --json` into a 0600 file (`enroll` must be the
   key's only permission; the key cannot ask for a decision, read or change configuration, or create keys). Build its
   package with `make-team-key-pkg.sh --kind enrolment --key-file <FILE> --output enrolment-key.pkg --version 1.0`: it
   installs `/Library/Application Support/Thoth/enrolment-key`, root-only, never copied to a user. Add it to the
   install policy beside `team-key`. Without it decisions still work; the Mac is just not listed. Enrolment never
   changes a decision and never loosens anything: an endpoint a key creates starts in `enforce`, and only a signed-in
   admin sets it to observe.
3. **Managed settings**: policy script `configure-claude-code.sh` with `$4` tenant slug, `$5` apex domain (blank for
   the default), `$6` credential path `team-key`, `$7` trust bundle path (blank for none), `$8` `yes` to write the
   hook policy, `$9` agent id. It writes `/Library/Application Support/ClaudeCode/managed-settings.json` (the hook,
   `allowManagedHooksOnly`) and a state file; it refuses a managed settings file it did not write (exit 20).
4. **Per-user delivery**: policy script `deliver-thoth-credentials.sh` with `$4` `dscl` (default, reads the user's
   email) or `shortname` and `$5` the email domain for `shortname` (an explicit address: the reference). As root it reads the root-only key and then writes
   `~/.thoth/proxy_api_key.json` and the user's `~/.claude/settings.json` `env` block **as the user**. It exits 40 if
   there is no usable email, 41 for a `settings.json` it did not write, 43 for a symbolic link where a folder
   belongs. Run configure and deliver **daily and at login**. With the enrolment key installed, each deliver run also
   runs `thoth hook enrol` as root and its log ends `enrol=ok`, `enrol=failed` or `enrol=missing`; a failed enrolment
   never fails the policy. Run configure first: enrolment reads the managed settings it writes.
5. **Extension attribute** `ea-thoth-status.sh` and two Smart Groups: not-ok (`state` is not `ok`) and drift
   (`managed=drift`, `creds=missing`, `creds=drift`). Look at the drift group each morning in week one. From thoth
   0.4.4 the attribute and the verify line also carry `key=ok|expiring|expired|rejected|unknown`, with the states
   `key-expiring` (14 days or fewer; verify exit code 16), `key-expired` (17) and `key-rejected` (18), so the not-ok
   group catches a key that needs replacing. A key expires 90 days after it is created unless given another
   lifetime, and then every tool call on every Mac that uses it is blocked: put the rotation date in a calendar.
   Aten has checked these statuses with automated tests only, not on a Mac enrolled in an MDM. Say so. With the
   enrolment key, a "Thoth not listed" group (the attribute contains `enrol=failed`, or `enrol=missing` on a Mac that
   has the enrolment key package) shows Macs the inventory does not list yet.
6. **Verify on the pilot Mac** with `thoth-verify.sh --min-version <X.Y.Z> --expect-hook --user <name>`, then
   `thoth hook doctor` (with the enrolment key, its `enrolment:` line says `enrolled <date> in fleet <FLEET_ID>`
   after the deliver policy has run), then ask Claude Code to read one file and confirm the decision in Thoth
   (`thothctl decisions list --agent-id <AGENT_ID> --limit 5`). For failures use `thoth-debug-endpoint`.

Do not deliver the hook as a `.mobileconfig` profile: `thoth hook doctor` reads settings files and reports
`hook=failed` for profile-configured Macs. Use one managed source per machine.

**Local scan (thoth 0.4.3 or later).** The hook no longer reads `THOTH_DATA_HANDLING_LOCAL_SCAN`. Its local scan of
withheld tool arguments is on unless the hook's own arguments say off: `thoth hook install claude-code
--data-handling-local-scan off` writes the flag, and a managed settings file can carry it. `"require_local_scan": true`
in the hook policy file requires the scan. `thoth hook doctor` prints the effective setting and where it comes from.
Turn the scan off only when the user asks for it.

**Privileges (temporary admin).** A user in a temporary admin session can edit root-owned files. The controls are
corrective and detective: the daily re-run restores the files and the extension attribute shows the drift.

### Other tooling (shorter)

- **Intune on macOS**: scripts take no arguments, so the kit's `make-intune-script.sh` generates one single-file
  script per setting and `detect-thoth-macos.sh` is the detection rule.
- **Santa**: an allow rule by the package's Team ID; read it with `codesign -dv` on the signed binary and use the
  kit's `santa-allow-thoth.sh`. Ask whether Santa is used before you plan for it.
- **Windows**: the Authenticode-signed `Thoth-x64.msi` plus the Intune deployment kit zip; allow it by publisher
  subject (`Aten Security Inc`) and chain, never by thumbprint (WDAC or AppLocker). The Windows hook has not been
  tested end to end. winget is not available.
- **Linux** (macOS is the primary target; Linux is secondary): the release carries the raw binaries and `.deb`/`.rpm`
  packages, and Aten's signed apt and yum repository serves them. The kit's installer pins the signing key's
  fingerprint, which you confirm out of band.
  - **Amazon Linux 2023** (x86_64 and arm64) is the first Linux target to plan for. Say exactly what has been done: the
    x86_64 install was tested by hand with the kit's installer; it is not yet in Aten's automated verification matrix,
    and the arm64 install on Amazon Linux 2023 has not been tested. An installer copy older than the fix for the
    key-import warning on Amazon Linux 2023 exits 62 ("could not import the key"; see `thoth-debug-endpoint`).
  - **Supported and verified automatically:** Debian 12, Ubuntu 22.04 and 24.04, and Rocky 9.
  - **Not supported:** Amazon Linux 2 (glibc 2.26) and RHEL, Rocky and Alma 8. The x86_64 packages declare
    `glibc >= 2.34`, so the package manager refuses them there. Do not suggest a workaround, a different build or a
    date; Aten has not committed to more distributions.

## 5. Ring, baseline, observe, enforce

1. **Ring 0**: the admin's Mac. Pass all checks in step 6 above.
2. **Ring 1**: 6 to 10 trusted people, added by hand to a static Smart Group. Check each person's
   `~/.claude/settings.json` first: an existing file Thoth did not write is never merged into (exit 41); the admin
   adds `"env": {"THOTH_USER_ID": "<their email>"}` by hand.
3. Keep the agent in **observe**. Behavioural baseline (https://docs.atensecurity.com/docs/operations/behavioural-baseline.md): an org admin runs
   `thothctl agents baseline start --agent-id <AGENT_ID>`; watch `baseline status` and `baseline report`; freeze
   with `baseline freeze`; a person with a second factor reviews and runs `baseline accept` (needs `--revision` and
   `--report-hash`) or `baseline decline`. The baseline proposes only. On platform v0.6.60 a new window needs 200 learned
   actions by default (50 before), with 5 sessions and 7 active days; `baseline status` shows progress.
4. **Observe to enforce**: `thothctl agents observe-summary --agent-id <AGENT_ID>` shows what enforcing would have
   held or denied and whether each readiness check passes. Report the checks as returned; do not state thresholds
   from memory. An admin decides and runs `thothctl agents mode set --agent-id <AGENT_ID> --mode enforce`.

## 6. Rotate, revoke, roll back

- **Rotate the key**: create a new key, build `team-key.pkg` with a higher `--version`, upload it, let install and
  deliver run (the new key is copied when the source changes), then `thothctl api-keys revoke` the old key.
- **Suspected leak**: revoke first, then replace.
- **One Mac**: `remove-claude-code-config.sh`, then `uninstall-thoth.sh` (in that order: with managed settings still
  naming a missing `thoth`, the hook blocks every call). Delete `~/.thoth/proxy_api_key.json`, the `THOTH_USER_ID`
  entry and the team-key file.
- **Everyone**: unscope the policies, run the removal as a one-off policy, revoke the key. Tell the group that
  Claude Code is no longer governed once the hook is removed.
- **Stop an incident**: `thothctl agents quarantine set --agent-id <AGENT_ID>` or `thothctl kill-switch --confirm`.
  A machine with no endpoint record (a hook-only machine that has not enrolled) has no endpoint to quarantine:
  quarantine its agent or revoke its key; with one team key, revoking blocks every Mac that uses it. Lift in separate
  steps (`thothctl kill-switch lift`), after the person's go; lifting needs a signed-in admin, never a key.

## Related skills

Debugging a machine: `thoth-debug-endpoint`. Fleets and endpoints as code: `thoth-configure`. MCP servers:
`thoth-mcp-proxy`. Profiles, rules and observe to enforce: `thoth-policies`. SDKs: `thoth-govern-agent`. Unexpected
decisions: `thoth-troubleshoot`.
