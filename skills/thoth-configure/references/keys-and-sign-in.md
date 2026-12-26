# API keys, and signing in to a customer-hosted deployment

Load this when a key is refused with `key_loosening_needs_person`, `device_config_needs_person`,
`settings_secret_with_loosening`, `key_issuer_required`, `key_exceeds_issuer` or `key_outlives_issuer`, when a key's
change comes back as `pending_approval`, when you plan automation that uses a key (Terraform, Pulumi, CI, a script), or
when you create a fleet enrolment key.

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
- **A key's loosening settings change is held, not applied** (platform v0.6.56).
  Data handling, the outside-recipient guard, the declared regulations, the SIEM
  decision stream, the SIEM destination and the alert webhook, MCP vendors, fleets,
  an agent's governance profile, its packs and their overrides, model artifacts, an
  existing agent's owner or approved tools (and registering an agent Thoth
  discovered), MDM and browser providers and browser policies, tool risk overrides,
  MCP control, the secret broker, the model router and applying an approved
  exception's policy change. Thoth answers 202 with `status` `pending_approval`, a
  `change_id`, each field it `loosens` and when it expires (seven days); nothing in
  that request applies. `thothctl` 0.4.7 says nothing changed and prints the approve
  command; the Terraform and Pulumi providers 0.1.29 stop the apply or update with
  an error naming the pending change (older providers can report an inconsistent
  result). A change that only tightens applies at once.
  - **Approving.** A signed-in org admin with a fresh second factor (on a keyless
    deployment, a fresh sign-in): `thothctl settings changes list`, `thothctl
    settings changes show <change id>` (the setting now, what it would set and each
    field it loosens), then `thothctl settings changes approve <change id>`, which
    asks for a typed confirmation, or `reject`. Or from an MCP client:
    `list_pending_settings_changes`, then `preview_settings_change_decision`, which
    the person confirms in the browser. An approval applies only while the setting
    is still what the key saw. Show the user the change and let them decide; never
    approve it for them, and never with a key.
  - **MDM and browser provider credentials** change only as a signed-in admin. A
    key's request that would change a provider's settings (credentials, where it
    connects, any field, secrets included) is refused with 403
    `device_config_needs_person`. A key can still create a provider, turn one on,
    rename or sync it; sending the stored settings back unchanged is not a change.
  - **A SIEM destination or alert webhook with a key takes two steps.** A held
    change never stores a token, so send the new token or signing secret on its own
    first (it applies at once), then the destination change, which waits for an
    admin. A request that does both is refused with 400
    `settings_secret_with_loosening` and changes nothing. Signed in as an admin, it
    is one step.
- **`thothctl confirm`** (thothctl 0.4.7) confirms, in your own terminal, a change
  you asked for through an MCP client, on a deployment without a dashboard. With no
  argument it lists your own pending confirmations; with the short code Thoth gave
  you it shows the change, asks you to type `confirm`, then asks you to sign in
  again for that one change. It refuses an API key and needs an interactive
  terminal: it is the person's step, never yours.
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
and the reason, never its contents. From 0.1.30 the Terraform and Pulumi providers' `org_api_key_file` reads the same two
forms; 0.1.29 or earlier needs a file holding only the key. Never print the file to check it. `thothctl api-keys list` shows who created each
key.
