# API keys, and signing in to a customer-hosted deployment

Load this when a key is refused with `key_loosening_needs_person`, `key_issuer_required`, `key_exceeds_issuer` or
`key_outlives_issuer`, when you plan automation that uses a key (Terraform, Pulumi, CI, a script), or when you create
a fleet enrolment key.

- **A key can only tighten**, including the key Terraform, Pulumi or CI uses.
  These need a signed-in person (`thothctl auth login`, or the browser approval
  link); a key is refused with `key_loosening_needs_person`: lifting an agent or
  endpoint quarantine or the kill switch, releasing an isolated session, setting
  an endpoint to observe or unblocking a discovered agent, moving an agent
  toward observe, declaring a tool less restricted, turning off or deleting an
  active policy rule, loosening sign-in security, changing the PAM approval
  settings other than turning them off, lowering the organisation floor, and
  accepting, declining or snoozing a recommendation. On platform v0.6.53 or
  later also:
  - **Endpoints.** A key can raise an endpoint's mode, remove agents from it,
    or move it between online, offline and stale. Lowering its mode, adding
    agents, and quarantining or releasing it are refused; Terraform shows the
    403 as an apply error. An endpoint registered by `thoth` or with a key
    starts in `enforce` from its first call, also in a dev environment; a
    signed-in admin with a recent second factor sets it to observe.
  - **Policy rules.** A key's edit to an active rule is staged: the active
    version stays in force until a person approves the edit, so a rule is never
    switched off while it waits. The Terraform provider reads it as the new
    content, `pending`.
  - **After a decline.** `thothctl agents mode set --after-decline` with a key
    can only make an agent's response to a declined action stricter.
  - **Self-approval and the SDK key.** A key cannot turn on
    `held_action_self_approval`, and rotating the deployment's SDK service key
    needs a signed-in admin with a recent second factor.

  Don't retry; hand the step to the user.
- **Creating or rotating a key with a key needs the `key_issuer` permission**
  (`key_issuer_required`). Only a signed-in organization admin can create a key
  that holds it: `thothctl api-keys create --organization --permission write
  --permission key_issuer` (`api-keys authorize` takes it too; thothctl 0.4.3 or
  later). A key can't create one with more authority than its own
  (`key_exceeds_issuer`) or one that outlives it (`key_outlives_issuer`). A key that
  already created keys keeps doing so for 90 days, with a warning.
- **A fleet enrolment key** (`thothctl api-keys create --fleet-id <fleet id>
  --permission enroll`, thoth 0.4.5 or later and platform v0.6.53 or later,
  dedicated or customer-hosted) lets a machine in that fleet list itself in the
  endpoint inventory, together with its agent key, and nothing else. `enroll`
  must be its only permission. Each such key creates at most 1000 endpoints. See
  `thoth-deploy-fleet`.
- **If `thothctl api-keys create` fails after the request was sent** (a
  timeout, a closed connection, a server error, an unreadable answer), a key may
  have been created. From thothctl 0.4.5 the error says so: find it with
  `thothctl api-keys list` and revoke it with `thothctl api-keys revoke` before
  running the command again. The command never retries by itself.

## Sign in to a customer-hosted deployment

`thothctl auth login --tenant-id <tenant> --admin-email <email> --govapi-url https://grid.<tenant>.<apex domain>`.
thothctl 0.4.5 or later works out where the sign-in returns to. With 0.4.4, also pass the `--redirect-uri` your
administrator gives you to `auth login`, and set `WORKOS_REDIRECT_URI` to the same value for commands that sign in
again, such as `api-keys create` (0.4.4 refuses without them: `redirect_uri is not an allowed CLI callback`). From
0.4.5 every command that connects takes `--redirect-uri`, which wins over the variable; when a deployment refuses
the return address, the message says so and names both.

**How long a sign-in lasts.** With thothctl 0.4.6 and platform v0.6.54 or later, on a deployment that uses keyless
sign-in and requires a fresh sign-in for sensitive actions, `thothctl auth login` lasts a working session: 6 hours
from the sign-in by default (the deployment can set 15 minutes to 12 hours), never extended. `thothctl` renews it
silently, prints when it ends, and when it ends says why and asks for `thothctl auth login`. Creating keys, changing
security settings or policies, and approvals still need a fresh sign-in first. Each renewal is checked with the
identity provider, so removing the person or ending their session stops it. `thothctl auth logout` ends the session on
the server and deletes the saved file. On any other deployment, or with an older thothctl or platform, the sign-in is
short-lived (about five minutes) and not renewed, so have the next command ready before signing in. The Claude Code
hook never renews a sign-in (`thoth-deploy-fleet`).

**Which email Thoth sees.** From thothctl 0.4.6, `thothctl auth login` prints `email:` beside `subject:`: the email
when the sign-in token carries it marked verified, or "not in token". `--json` adds `user_email`. Without a verified
email, approvals cannot check the person against whoever raised a held action, and an approval of a hold raised
under an email is refused with a message that says the sign-in carries no verified email (platform v0.6.54 or later).
That is fixed in the identity provider, not in Thoth.

**Key files.** From thothctl 0.4.6, `--org-api-key-file` (`THOTH_ORG_API_KEY_FILE`) and `api-keys authorize
--api-key-file` accept the file `thothctl api-keys create --json > key.json` saves, as well as a file holding only the
key. An empty file, JSON without an `api_key` string, or more than one key is refused with a message naming the file
and the reason, never its contents. Never print the file to check it. `thothctl api-keys list` shows who created each
key.
