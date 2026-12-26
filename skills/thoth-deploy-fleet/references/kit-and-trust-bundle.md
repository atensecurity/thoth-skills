# The hook's credential, the trust bundle, and setting up one Mac

Load this before distributing a trust bundle, before setting up a Mac without Jamf or Intune, when an admin's own Mac
joins a pilot, or when deciding whether developers sign in or use an agent key.

## Which credential the hook sends (thoth 0.4.6 or later)

- By default the hook sends **only the agent's key** (`THOTH_API_KEY`, `THOTH_API_KEY_FILE` or
  `~/.thoth/proxy_api_key.json`) and never a sign-in saved on the machine. Without a key it blocks the call and says so,
  even when a sign-in is saved.
- thoth 0.4.5 and earlier sent a saved sign-in (`thoth auth login` or `thothctl auth login`) first. On a machine where
  an admin or approver had signed in, every hook decision was made as that person, who then could not approve the
  holds the hook raised. Upgrade the pilot to 0.4.6 before an admin's own Mac joins it.
- For a deployment where each developer signs in instead, the hook is installed with `thoth hook install claude-code
  --credential session` (the kit's configure scripts write it for the `user-login` path). It then sends only the
  signed-in person's session, never a key. The flag is read from the hook's arguments only, never from the
  environment. Per-user sign-in for laptops on a customer-hosted keyless stack remains planned, not available
  (`thoth-deploy-fleet`, section 3).
- `thoth hook doctor` names the credential the next call will use (a key by prefix and key id, a sign-in by subject;
  never the secret) and warns about an ignored or missing one.

## The trust bundle

- **Check it before distributing it.** `thoth hook trust-bundle verify-live <FILE>` (thoth 0.4.6 or later; `--host`,
  and `--port` for a port forward) verifies the bundle's signature and validity, prints its tenant, apex domain, key,
  validity and pins, then connects to `enforce.<tenant>.<apex domain>` without sending a request or a credential and
  prints the key the enforcer serves beside the bundle's pins. It exits 0 only when the signature, the validity window,
  the certificate and a pin all pass; otherwise it says not to distribute the bundle. Run it from a machine that can
  reach the enforcer, and do not distribute a bundle it fails.
- The kit's `configure-claude-code.sh` prints the bundle's pins when it installs one, so the MDM log can be compared
  with that check. Installing still needs no network.
- **Decision receipt key.** A bundle can carry the deployment's decision receipt public key, signed by Aten with the
  rest of the bundle. With it, the hook lets an agent that Thoth said is in observe keep working while the enforcer
  cannot be reached (`thoth-debug-endpoint`); without it, an unreachable enforcer blocks every call. The customer sends
  the public key with the certificate pin when asking Aten for a bundle. A bundle that carries the key needs thoth
  0.4.6 or later: an older hook or `thoth run` refuses it and blocks every call, so update every machine first.
  Existing bundles stay valid.
- `thoth hook doctor` (0.4.6 or later) warns when the bundle pins one enforcer key and lists no next key (a key
  rotation would then block every call until a new bundle arrives), and when the bundle, the machine's key and the
  fleet enrolment key all expire within 7 days of each other.
- **A local port forward instead of a network path.** The hook connects to `enforce.<tenant>.<apex domain>` on port
  443 by default. On a Mac an unprivileged port forward cannot listen on `127.0.0.1:443`. For a pilot Mac that reaches
  a customer-hosted enforcer only through a local port forward, thoth 0.4.8 or later takes the forward's port:
  `thoth hook install claude-code --enforcer-port <PORT>` beside the usual options. Only the port changes; the name, the
  TLS check and the bundle's pins stay the same. If the kit's `configure-claude-code.sh` lists `--enforcer-port` in its
  opening comments, set it there (Jamf `$10`) so managed settings carry it; an older kit has no such option. For a
  fleet, use a network path (a VPN or private connectivity), not port forwards.

## Scanning what tools return

With thoth 0.4.8 and platform v0.6.60 the hook can also scan tool output on the machine, for policy rules with
`after_class` (`thoth-policies`, `references/session-and-class-rules.md`). It is off by default and uses patterns, so it can
miss data. If the kit's `configure-claude-code.sh` lists `--scan-output` in its opening comments, set it to `on` there
(Jamf `$11`), and on every later run too: each run writes the whole settings file, so leaving it out turns the scan
off. An older kit has no such option. Turn it on only when the user asks, on one pilot machine first, then run
`thoth hook doctor`, which fails when the platform is too old to accept the reports.

## The managed hook covers every account on the Mac

Managed settings with `allowManagedHooksOnly` apply to every account on the Mac and block every Claude Code session
for an account that has no key and `THOTH_USER_ID` yet. From the kit that accompanies thoth 0.4.6,
`configure-claude-code.sh` warns about this on every run. Deliver every account's credentials first. For one person
trying Thoth on their own Mac, `thoth hook install claude-code --scope local` or `--scope user` is a lighter
alternative that is not tamper-proof: the user can remove it. Say so.

## One Mac without an MDM

The kit's `macos/MANUAL_ONE_MAC.md` (from the kit that accompanies thoth 0.4.6; not yet tested in a customer tenant)
sets up one Mac by hand with the same scripts as a Jamf rollout: install, trust bundle, key package, the managed hook
with a dry run first, each account's credentials, a check with `thoth hook doctor`, and rollback. Follow it step by
step and stop for the person's go before each step that changes the Mac for every account.

## Delivering credentials with an explicit address

`deliver-thoth-credentials.sh` (kit with thoth 0.4.6) takes an explicit `--email`, which needs `--user`, the account
it belongs to; it never falls back to the console user. In Jamf, for a policy scoped to one Mac, `$4` can be the
address and `$5` must then name the account. `--merge-settings` (not in Jamf mode) backs up an existing
`~/.claude/settings.json` and merges only `env.THOTH_USER_ID` into it; without it, a settings file the script did not
write is never touched (exit 41). If `thoth` was installed with Homebrew, `configure-claude-code.sh
--copy-thoth-from <PATH> --thoth-sha256 <HEX>` copies `thoth` into a root-owned `/opt/thoth/bin/` after checking its
SHA-256 against the release checksums and its signature; a user-writable `thoth` is still refused.
