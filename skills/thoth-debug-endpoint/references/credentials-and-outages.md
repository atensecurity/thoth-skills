# The hook's credential, outages, and self-protection (thoth 0.4.6)

Load this when the hook says it has no agent key, when `thoth hook doctor` prints a credential line or an opening
warning, when the hook let a call through because Thoth could not be reached, or when it printed `Thoth refused this
command`.

## Which credential the hook sends

- By default the hook sends **only the agent's key**: `THOTH_API_KEY`, `THOTH_API_KEY_FILE` or
  `~/.thoth/proxy_api_key.json`, in that order. It never sends a sign-in saved on the machine. Without a key it blocks
  the call: `Thoth hook: this machine has no agent key for the hook ...`. When the message adds `A saved Thoth sign-in
  was found`, someone signed in on this machine, but the hook still uses keys only.
- Installed with `thoth hook install claude-code --credential session`, the hook sends only the signed-in person's
  `thoth auth login` session and never a key; without a sign-in it says to run `thoth auth login`. The flag is read
  from the hook's arguments only. Whether a deployment uses keys or per-person sign-in is the administrator's decision
  (`thoth-deploy-fleet`); never switch modes to get past a block. The hook never renews a sign-in, so per-user sign-in
  on a customer-hosted keyless stack would block at expiry; `thothctl`'s own working session does not change this.
- thoth 0.4.5 and earlier sent a saved sign-in first, so on a machine where an admin or approver had signed in, every
  decision was made as that person, who then could not approve the holds the hook raised. Upgrade.
- `thoth hook doctor` prints which credential the next call will use (a key by prefix and key id, a sign-in by
  subject; never the secret), warns when a credential of the other kind is on the machine and ignored, and warns when
  there is none. The person shown as raising an action is still `THOTH_USER_ID`.

## When Thoth cannot be reached

- The hook lets a call through only when all of these hold: the enforcer could not be reached (the connection failed,
  or the request timed out or got HTTP 502, 503 or 504 **and** a short health check of the same host failed too); this
  machine kept a decision signed by Thoth, less than 12 hours old, saying the agent is in observe; no later answer said
  otherwise (a decision that was not observe, a refused key, or containment: the kill switch, a quarantined agent or
  endpoint, an isolated session); the call passed the hook's own checks on this machine; and its arguments are 64 KiB
  or smaller.
- It then prints one line on stderr (`Thoth could not be reached, so <tool> was allowed because this agent is in
  observe mode; ...`) and adds the call to `~/.thoth/hook-offline/allowed-while-unreachable.jsonl`, with arguments
  redacted and cut short. These calls are not sent to Thoth.
- If the health check answers, the call is blocked as an error. Enforce, missing or older evidence, containment, a
  refused key, an HTTP 500 and every other answer still block.
- On a dedicated or customer-hosted deployment this works only when the trust bundle carries the deployment's decision
  receipt key; `thoth hook doctor` prints its fingerprint. Without it, an unreachable enforcer blocks every call. A
  bundle that carries the key needs thoth 0.4.6 or later on the machine: an older hook refuses it and blocks every call.
- Never put an agent in observe, or suggest it, to ride out an outage. That is a loosening only a signed-in admin
  decides, and the fix is the network path (section 3 of the skill).

### A Mac that reaches the enforcer through a local port forward

- The hook connects to `enforce.<tenant>.<apex domain>` on port 443 unless it was installed with another port. With
  `/etc/hosts` mapping the name to `127.0.0.1` and a port forward listening on another port (such as 9443), a hook on
  443 fails to connect on every call: enforce blocks, and observe lets a call through only with a recent signed observe
  decision. A forward on `127.0.0.1:443` cannot be opened by a standard user on macOS (only
  the wildcard address takes a port below 1024), and the forwarding tool may fail without saying so.
- `thoth hook trust-bundle verify-live <FILE> --port 9443` still checks the certificate and pins through the forward.
- Fix for a fleet: give the Macs a network path to the enforcer (VPN or private connectivity).
- Fix for one pilot Mac (thoth 0.4.8 or later): an administrator reinstalls the hook with its usual options plus
  `--enforcer-port 9443`. Only the port changes: the name, the TLS check and the bundle's pins stay the same, so a
  listener without the pinned key is refused before anything is sent. The port is read only from the hook's own
  arguments, never from the environment. An invalid port, or a port with `--runtime shared`, blocks every call. thoth
  0.4.7 or earlier has no such setting.
- Check it: `thoth hook doctor` prints `enforcer port:` and tests that port, and
  `thoth hook verify-endpoint --port 9443` (with the tenant, apex and bundle options) probes it. When the forward stops,
  the enforcer is unreachable and the rules above apply.

## Doctor's opening warnings

- The trust bundle pins one enforcer key and lists no next key: a key rotation would block every call until a new
  bundle arrives. Ask Aten for a bundle with a next key.
- The expiry dates of the trust bundle, this machine's key and the fleet enrolment key (read from the
  `enrolment-key-expires-at` file the enterprise kit installs), with a warning when they all fall within 7 days of each
  other. Stagger the renewals.
- Warnings only: the exit code is unchanged.
- Before a new bundle is distributed, `thoth hook trust-bundle verify-live <FILE>` (`--host`, and `--port` for a port
  forward) checks its signature and validity and compares the key the live enforcer serves with the bundle's pins,
  without sending a request or a credential; it exits 0 only when all pass.

## Self-protection refusals

- The hook refuses a command that would read, change or run something that protects it: its state folder, Claude Code
  settings, the hook policy and trust bundle, credential variables, an environment dump, a nested Claude Code session,
  or a destructive git command. From 0.4.6 every refusal names the program, the path or text it matched, and the rule.
- From 0.4.6 the hook parses shell commands. A protected path that is only printed (`echo`, `printf`), written into a
  log file, fed to `cat` or `tee` in a heredoc, used as a commit message or searched for with `grep` is allowed when
  every other command on the line is an everyday command (such as `cat`, `ls`, `mkdir`, `git add`, `git commit`,
  `git status`) called by bare name with safe options. Giving the path to a program, reading or writing it through a
  redirection, setting a variable to it, naming it beside a program Thoth does not know to be safe, or writing into a
  file that runs or configures programs (git configuration and hooks, shell start-up files, service units, scheduled
  jobs) is still refused, and so is anything the hook cannot parse.
- A `thothctl` command given a file in `.thoth`, such as a saved sign-in, is refused on purpose: an agent may not use
  a person's admin session. The person runs the command themselves, or the agent uses an API key meant for automation
  (`--org-api-key-file`, kept outside `.thoth`).
- Expected and not tunable. If the command was harmless, put the text in a command of its own, as the message
  suggests. Never rewrite a command to slip past a rule. thoth 0.4.5 or earlier refused any mention of a protected
  path with one generic sentence: upgrade.
