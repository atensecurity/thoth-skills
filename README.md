# Thoth skills for AI coding agents

Skills that teach Claude Code, Codex and other agents how to work with
[Thoth](https://docs.atensecurity.com), the runtime enforcement layer for AI
agents by Aten Security. Thoth evaluates each agent action before it executes
and returns `ALLOW`, `STEP_UP` or `BLOCK` (shown as `DENY` in the dashboard
and `thothctl`).

| Skill | Helps your agent |
| --- | --- |
| `thoth-govern-agent` | Put an agent's tool calls behind Thoth with the Python, TypeScript or Go SDK, roll it out in observe mode, and verify the first decisions |
| `thoth-policies` | Choose a profile, confirm tool declarations, write policy rules (`thoth_policy`, `thothctl governance policies`), draft rules from a policy document, move agents from observe to enforce, approve held calls and let calls like them run for a limited time, handle exceptions |
| `thoth-configure` | Configure Thoth with Terraform, Pulumi, `thothctl` or the Thoth configuration MCP server, including team, sign-in security, fleets, endpoints and Slack approvals with the official app |
| `thoth-deploy-fleet` | Roll Thoth out to managed endpoints (Jamf Pro first, then Intune, Santa, Windows, Linux): check the hook's prerequisite, choose the credential path, list machines with a fleet enrolment key, run a pilot ring, learn a baseline, move from observe to enforce, roll back, and say plainly what Thoth cannot govern today |
| `thoth-mcp-proxy` | Govern MCP servers used by Claude Desktop, Claude Code or Cursor with the `thoth` proxy, on a dedicated or customer-hosted stack or on the shared runtime of a trial or self-serve workspace, and manage the endpoints it runs on |
| `thoth-troubleshoot` | Tell a policy refusal from a service error or a billing limit, read a decision's explanation, check that enforcement works with `thothctl verify enforcement`, explain a key's change held for an admin, resolve held actions, recover a quarantined agent or endpoint |
| `thoth-enterprise-overview` | Get oriented before an Enterprise onboarding: what a dedicated deployment is, what to have ready, the order of the work and which skill covers each part. The detailed onboarding pack comes from Aten with the enterprise deployment kit |
| `thoth-debug-endpoint` | Diagnose a managed Mac or Linux machine that is blocked, ungoverned or failing a check: read the hook's block message, test whether the decision service is reachable, interpret the verify script and extension attribute, find the decision behind a refusal, rotate keys |

The skills follow the open [Agent Skills](https://agentskills.io) format. They
link to the live Thoth documentation for versions and exact APIs, so they stay
current as Thoth changes.

## Install

Before you start onboarding: install the `thoth` CLI
([release channels](https://docs.atensecurity.com/docs/deployments/release-channels)),
install the skills with the command below, add the skills from your enterprise
kit if you were sent one that has a `skills/` folder, then start a new session
in your agent.

```bash
curl -fsSL https://raw.githubusercontent.com/atensecurity/thoth-skills/main/install.sh | sh
```

One script, for every agent it finds on your machine (it says which; choose
with `--agent claude`, `--agent codex` or `--agent all`):

- It installs the **latest release**, not a moving branch. It downloads the
  release's archive and `checksums.txt` and writes nothing unless the archive's
  SHA-256 is the one listed. `--ref vX.Y.Z` picks another release (0.1.19 or
  later; earlier releases have no checksums).
- **Claude Code**: when the `claude` command is on your `PATH`, it runs
  `claude plugin marketplace add atensecurity/thoth-skills` and
  `claude plugin install thoth@atensecurity` for you, so
  `claude plugin update thoth@atensecurity` keeps working. When it is not, it
  copies the checked skill folders into `~/.claude/skills`. It never does both;
  `--claude-via copy` asks for the copy.
- **Codex and other agents**: it copies the checked skill folders into
  `~/.agents/skills`, where Codex loads them (restart Codex if they don't
  appear).
- It prints each skill, where it came from and where it was written. Run it
  again to update. `--uninstall` removes what it recorded in
  `.thoth-skills-installed`, and nothing else. `--dry-run` checks everything and
  writes nothing.

It needs `sh`, `curl` or `wget`, `tar`, and `sha256sum` or `shasum`. It never
asks for `sudo`, never runs anything it downloaded, never reads or prints a
key, writes only `thoth-*` folders, and does not write through symbolic links.
Other options: `--project` (this repository only), `--dir <path>`,
`--track-main` (the unreleased `main` branch, not verified). `sh install.sh
--help` lists them. With the one-line form, pass options after `sh -s --`.

### Check it before you run it

The one-line form runs whatever that address serves at that moment. To read or
check the script first, which we recommend for an Enterprise deployment,
download it from a [release](https://github.com/atensecurity/thoth-skills/releases)
and run it from the file:

```bash
V=vX.Y.Z   # the release you chose
curl -fsSLO "https://github.com/atensecurity/thoth-skills/releases/download/$V/install.sh"
curl -fsSLO "https://github.com/atensecurity/thoth-skills/releases/download/$V/checksums.txt"
grep ' install.sh$' checksums.txt | shasum -a 256 -c -   # Linux: sha256sum -c -
less install.sh
sh install.sh --ref "$V"
```

`--ref` installs exactly that release for every agent and pins Claude Code's
marketplace to it.

What the checks cover, and what they don't:

- `checksums.txt` is published with the release, beside the files it lists. It
  catches a damaged, cut-off or swapped download. It cannot catch a release
  that was changed at GitHub itself: you are trusting GitHub, HTTPS and Aten's
  control of this repository. Each release is a signed tag made by Aten's
  release automation, which GitHub shows as Verified on the
  [tags page](https://github.com/atensecurity/thoth-skills/tags).
- The one-line form does not check the script; it checks what the script
  downloads.
- When Claude Code installs the plugin, Claude Code fetches this repository
  itself and the script's checksum does not cover that. Without `--ref` it
  follows the `main` branch. Use `--ref` to pin it, or `--claude-via copy` for
  a copy checked against `checksums.txt`.
- If Claude Code already has the Thoth plugin from an earlier install, it
  keeps the source that install used (the `main` branch, or the release it was
  pinned to) and will not change it in place. The script checks this before it
  writes anything and stops with the two ways forward: run it again the way
  that matches what Claude Code has, or run
  `claude plugin marketplace remove atensecurity` first to switch. Removing the
  marketplace also uninstalls the plugin and deletes its saved options.
- Skills are instructions your agent follows. Read them as you would read code
  you are about to run: they are the Markdown files under [`skills/`](skills).

### Skills from an enterprise kit

Enterprise customers receive an enterprise deployment kit from Aten, with its
SHA-256 sent separately. The script never downloads a kit and takes no address
for one. Give it the file you were sent:

```bash
sh install.sh --kit ./thoth-enterprise-kit.zip --kit-sha256 <the value Aten sent you separately>
```

One run installs the public skills and the skills in the kit's `skills/`
folder, for every agent selected, and prints one list of what came from where.
Add `--ref vX.Y.Z` to the same command to pin the public skills to a release
in that run.

- The kit is checked first: the archive against the SHA-256 you pass (and the
  `.sha256` file beside it, when there is one), then every file against the
  kit's own list, `KIT_FILES.sha256`. If anything differs, nothing is
  installed. Only files on that list are copied. Opening the archive needs
  `unzip`.
- `--kit ./thoth-enterprise-kit` takes the unpacked folder. It is checked
  against `KIT_FILES.sha256`; compare the archive's SHA-256 yourself before you
  unpack it. `--kit-sha256` is refused with a folder.
- A kit without a `skills/` folder installs nothing extra: the script says
  "This kit carries no skills" and carries on.
- `--kit-only` installs only the kit's skills and downloads nothing.
- If the kit and the public skills carry a skill with the same name, the
  script stops and writes nothing.
- For Claude Code, the kit's skills are copied into `~/.claude/skills` even
  when the public skills are the plugin: a kit is private and cannot come from
  a marketplace.
- `sh install.sh --uninstall --kit-only` removes only the kit's skills.

Do not publish a kit's skills or commit them to a public repository.

### Windows

The script is POSIX `sh` and does not run in PowerShell. In WSL, use it as on
Linux. In PowerShell, for Claude Code run the two `claude plugin` commands
under "Claude Code, by hand" below. For Codex and other agents:

```powershell
$v = "X.Y.Z"   # the release you chose, without the v
$base = "https://github.com/atensecurity/thoth-skills/releases/download/v$v"
Invoke-WebRequest "$base/thoth-skills-$v.tar.gz" -OutFile "thoth-skills-$v.tar.gz"
Invoke-WebRequest "$base/checksums.txt" -OutFile "checksums.txt"
(Get-FileHash "thoth-skills-$v.tar.gz" -Algorithm SHA256).Hash.ToLower()
Select-String "thoth-skills-$v.tar.gz" checksums.txt   # the two values must be identical; stop if they are not
tar -xzf "thoth-skills-$v.tar.gz"
New-Item -ItemType Directory -Force "$HOME\.agents\skills" | Out-Null
Copy-Item -Recurse -Force "thoth-skills-$v\skills\thoth-*" "$HOME\.agents\skills\"
```

For a kit: compare `(Get-FileHash thoth-enterprise-kit.zip -Algorithm
SHA256).Hash.ToLower()` with the value Aten sent you, unpack it with
`Expand-Archive`, and copy each `skills\thoth-*` folder into
`$HOME\.agents\skills` (Codex) or `$HOME\.claude\skills` (Claude Code).

### Claude Code, by hand

```bash
claude plugin marketplace add atensecurity/thoth-skills
claude plugin install thoth@atensecurity
```

Or, inside a session: `/plugin install thoth --marketplace atensecurity/thoth-skills`.
Update with `claude plugin update thoth@atensecurity`.

A Codex plugin listing is pending OpenAI's review; until then, use the script.

### Other agents

Download a release archive, compare it with `checksums.txt`, and copy the
`thoth-*` folders under `skills/` into your agent's skills directory, for
example `.agents/skills/` in a repository (shared with your team) or
`~/.agents/skills/` for yourself.

## Use

Ask your agent in plain language, for example:

- "Put this agent's tool calls behind Thoth."
- "Which Thoth profile fits this agent, and what would it step up or block?"
- "Manage our Thoth governance settings in Terraform."
- "Why did Thoth refuse this tool call?"
- "Roll Thoth out to our Mac fleet with Jamf, starting with one machine."
- "This Mac blocks every Claude Code tool call. Work out why."

You need a Thoth workspace. Start a trial at
[start.atensecurity.com](https://start.atensecurity.com/trial). Your agent
will ask for your tenant ID, API URL and key; keep keys in environment
variables or a secret manager, never in code.

## What the skills will and won't do

- They keep enforcement fail-closed and never add a fallback that calls a tool
  without a Thoth decision.
- They show a plan or a server-generated preview before any configuration
  change, and configuration commits made while signed in need your approval in
  the browser.
- They don't make compliance or certification claims.

## What the skills connect to

The plugin contains instructions only: no hooks, scripts, MCP servers or
bundled code, and it sends nothing on its own. When you use a skill, your agent
may make these requests with your tools and credentials:

- **Thoth documentation.** It reads public pages from
  `https://docs.atensecurity.com` (Markdown pages and `llms.txt`) to get current
  versions and APIs. These requests carry no data from your session.
- **Your Thoth workspace, when you ask.** It runs the tools you choose
  (`thothctl`, the Terraform or Pulumi provider, the Thoth SDKs, or the Thoth
  configuration MCP server) against your own workspace, which sends the
  configuration changes and decision requests you approve. Your workspace
  keeps its configuration and decision evidence under your agreement with Aten
  Security and the [privacy policy](https://atensecurity.com/legal/privacy/).
- **Package registries, when you install something.** Installing an SDK,
  provider or the `thoth` CLI fetches it from where it is published: PyPI, npm,
  the Go module proxy, the Terraform Registry, or the release channel named in
  the Thoth docs.

## Support

Documentation: [docs.atensecurity.com/docs/agent-skills](https://docs.atensecurity.com/docs/agent-skills).
Help: [atensecurity.com/support](https://atensecurity.com/support/) or
support@atensecurity.com.

This repository is published from the Aten Security monorepo; pull requests
here are reviewed and applied upstream.

## License

Apache-2.0. See [LICENSE](LICENSE).
