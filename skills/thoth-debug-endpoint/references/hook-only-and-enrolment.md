# A machine with only the hook, and fleet enrolment

Load this when a machine runs only the Claude Code hook on a dedicated or customer-hosted deployment, when
`thoth hook doctor` prints an `enrolment:` line, or when the administrator asks how to contain or list such a machine.

**Hook-only machines (platform v0.6.53 or later, dedicated or customer-hosted).** A machine that runs only the
Claude Code hook usually has no endpoint record. Its calls are decided under the agent's key from the first call,
in the agent's mode, so a new machine can start in observe. Before v0.6.53 such a machine with an organization or
agent key had every call refused until something registered it. A registered machine that is quarantined is still
blocked. To contain a machine that is not registered, quarantine its agent (`thothctl agents quarantine set
--agent-id <id>`) or revoke its key: there is no endpoint record to quarantine. With one shared team key, revoking
the key blocks every machine that uses it.

**Enrolment (thoth 0.4.5 or later, dedicated or customer-hosted).** A machine can list itself in the endpoint
inventory with a fleet enrolment key, which an admin creates with `thothctl api-keys create --fleet-id <fleet id>
--permission enroll` (`enroll` must be its only permission). The key can do nothing else: it cannot ask for a
decision, read or change configuration, or create keys, and each enrolment must also present the agent key the
hook uses. `thoth hook enrol` reads it from a root-only file (`/Library/Application Support/Thoth/enrolment-key`
on macOS, `/etc/thoth/enrolment-key` on Linux, or `THOTH_ENROLMENT_KEY_FILE` when you run it yourself), connects
exactly as the hook does, and records its result in `~/.thoth/enrolment-state.json`. Running it again is safe, and a
machine registered another way is left to the admin and counts as success. The hook also starts it in the background
on first use when that file is in place (a root-owned file only its owner can read); the tool call never waits for it,
and a failed attempt is retried after an hour. Enrolment never sends a mode, never prints a key and never changes a
decision. It is refused with `--runtime shared`: the shared runtime has no endpoint inventory. With the deployment
kit that accompanies thoth 0.4.5, the deliver policy runs the enrolment as root and its log ends `enrol=ok`,
`enrol=failed` or `enrol=missing`; a failed enrolment never fails the policy.
