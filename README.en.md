<p align="center">
  <img src="docs/assets/banner.png" alt="LLM Dev Framework — build software with AI agents, without repeating the same mistakes" width="100%">
</p>

<p align="center">
  <a href="https://github.com/Nashova/LLM-Dev-Framework/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/Nashova/LLM-Dev-Framework/actions/workflows/ci.yml/badge.svg"></a>
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/license-MIT-blue.svg"></a>
  <img alt="Scripts in PowerShell and Bash" src="https://img.shields.io/badge/scripts-PowerShell%20%2B%20Bash-5391FE.svg">
  <img alt="Works with Claude, Gemini, Cursor, Copilot and Windsurf" src="https://img.shields.io/badge/works%20with-Claude%20%C2%B7%20Gemini%20%C2%B7%20Cursor%20%C2%B7%20Copilot%20%C2%B7%20Windsurf-8A5A2B.svg">
</p>

<p align="center"><a href="README.md">Español</a> · <b>English</b></p>

# LLM Dev Framework

> **An LLM that repeats the same mistake is not a model failure — it is evidence that the lesson was never written down where the AI would read it again at the moment it matters.**

A universal, reusable framework to build, audit and maintain software **with** language models (Claude, Gemini, Antigravity, Cursor, Copilot, Windsurf, ChatGPT or any AI agent) as active technical collaborators — removing the trial-and-error loop.

It is not a library or a code generator: it is a set of **documents, templates, skills and scripts** that you copy into your project so that any LLM working on it finds the rules, the context and the tools exactly where it will read them when they matter.

> **Language note.** The documentation (guides, patterns, skills, templates and case studies) is written in **Spanish**; this README is the English entry point. The scripts are language-neutral. Translations and corrections are welcome — see [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Contents

- [What is inside](#what-is-inside)
- [Quick start](#quick-start)
- [Skills: protocols that trigger themselves](#skills-protocols-that-trigger-themselves)
- [Architecture patterns](#architecture-patterns)
- [Workflows and reference](#workflows-and-reference)
- [Does it work with a local or small model?](#does-it-work-with-a-local-or-small-model)
- [Where this comes from](#where-this-comes-from)
- [How to consume this repo](#how-to-consume-this-repo)
- [Scope, requirements and quality](#scope-requirements-and-quality)
- [Contributing](#contributing) · [License](#license)

## What is inside

| Component | What it is | Where |
|---|---|---|
| **Master guide** | The single source of truth every AI reads: rules, workflow and definition of done. | [`AGENT_GUIDE.md`](AGENT_GUIDE.md) |
| **23 skills** | Protocols that activate themselves when needed (verify before claiming, risky-change gate, UX/visual audit, token economy, authorization boundaries…). | [`skills/`](skills/README.md) |
| **51 patterns** | Architecture, UX, security and human-AI operation patterns, each born from a real incident. | [`docs/03_architecture_patterns/`](docs/03_architecture_patterns) |
| **23 workflows** | Situation-based operational playbooks: traceable changes, PR review, environment promotion, read-only production diagnosis, UI parity… | [`docs/04_workflows/`](docs/04_workflows/README.md) |
| **Reference & incidents** | 292 anonymized real incidents catalog, curated lessons by theme and unified glossary. | [`docs/05_reference/`](docs/05_reference/lessons-by-theme.md) |
| **35 templates** | Ready-to-copy governance: discovery, developer spec, acceptance test plans, security audit, postmortem, SOP, session handoff, start prompt… | [`docs/02_governance_templates/`](docs/02_governance_templates/README.md) |
| **11 principles** | Philosophy of human-AI collaboration, authorization boundaries, honest reporting, context economy and session continuity. | [`docs/00_philosophy/`](docs/00_philosophy) |
| **Scripts & hooks** | 13 **PowerShell & Bash** pairs + 3 **Python** tools (`file-map`, `patchlib`, `ratchet`) + 2 Git hooks (`commit-msg`, `pre-push`). | [`scripts/`](scripts/README.md) |
| **Case studies** | 5 real systems published **anonymized** (Cases A–E + Case A addendum) plus a self-audit. | [`examples/`](examples) |

## Quick start

Run every command **from the root of your project**, not from the framework repo. `$FW` is the path where you cloned it.

```bash
git clone https://github.com/Nashova/LLM-Dev-Framework.git
FW="$PWD/LLM-Dev-Framework"

cd /path/to/your-project
cp "$FW/AGENT_GUIDE.md" .                                       # 1. adapt the <!-- TODO --> sections to your project
bash "$FW/scripts/bootstrap-ai.sh"                              #    generates CLAUDE.md, GEMINI.md, AGENTS.md, .cursorrules…
bash "$FW/scripts/install-skills.sh" --target . --tool claude   # 4. install the skills (or cursor, copilot, windsurf…)
```

On Windows every script has a `.ps1` twin: `powershell -File $FW\scripts\bootstrap-ai.ps1`.

The full step-by-step guide (documentation templates, script configuration, continuous verification) is in [`docs/01_bootstrap/new-project-checklist.md`](docs/01_bootstrap/new-project-checklist.md) and, per AI tool, in [`docs/01_bootstrap/llm-setup-guide.md`](docs/01_bootstrap/llm-setup-guide.md).

## Skills: protocols that trigger themselves

A rule written in a 400-line document is read once and forgotten. A **skill** with the right description activates exactly when it is needed. They are written once and an installer translates them to the native format of each tool:

| Skill | Triggers when… |
|---|---|
| [`verify-before-claiming`](skills/verify-before-claiming/SKILL.md) | you are about to claim something exists, does not exist or is in use: it checks against the real state (it targets an LLM's most expensive error — asserting something false with confidence). |
| [`safe-change-gate`](skills/safe-change-gate/SKILL.md) | you are about to make a risky change: migrations, permissions, CI/CD, protected files or scripts against a shared environment. |
| [`project-onboarding`](skills/project-onboarding/SKILL.md) | a session starts or the context changes: it gets the real state of the project. |
| [`doc-drift-check`](skills/doc-drift-check/SKILL.md) | before a PR or release, or after a refactor: it detects documentation that no longer tells the truth. |
| [`incident-capture`](skills/incident-capture/SKILL.md) | the root cause of a real incident has been found: it records it in the catalog so it does not happen again. |
| [`requirements-intake`](skills/requirements-intake/SKILL.md) | an unspecified business request arrives: it turns it into a formal, traceable requirement. |
| [`ship-changes`](skills/ship-changes/SKILL.md) | someone asks to commit, push, deploy or open the PR: it uses the project's pipeline instead of raw git. |
| [`small-model-handoff`](skills/small-model-handoff/SKILL.md) | you work with a small or local model: it prepares the task so it can be executed reliably. |
| [`pre-publication-audit`](skills/pre-publication-audit/SKILL.md) | a repo is about to go public or be handed to a third party: it audits secrets, customer data and history. |
| [`ux-design-audit`](skills/ux-design-audit/SKILL.md) | you are designing or auditing a web, mobile or desktop UI: removes technical jargon, generic AI clichés, nested scrollbars and enforces live visual verification. |
| [`production-readonly-diagnosis`](skills/production-readonly-diagnosis/SKILL.md) | diagnosing production issues read-only from live evidence without mutating state. |
| [`release-promotion`](skills/release-promotion/SKILL.md) | promoting environment branches, releasing changes or applying chain hotfixes. |
| [`ui-parity-validation`](skills/ui-parity-validation/SKILL.md) | validating a UI framework migration or redesign with measured parity checks. |
| [`session-handoff`](skills/session-handoff/SKILL.md) | ending or resuming sessions cleanly across people or models without leaking credentials. |
| [`token-economy`](skills/token-economy/SKILL.md) | reading large files (`file-map.py`) or running noisy commands (`compact-run`) efficiently. |
| [`work-item-hygiene`](skills/work-item-hygiene/SKILL.md) | creating or updating work items without fabricated IDs or environment mismatches. |
| [`pr-flow`](skills/pr-flow/SKILL.md) | opening, reviewing, merging or completing PRs under protected-branch rules. |
| [`knowledge-capture`](skills/knowledge-capture/SKILL.md) | recording domain rules and verified findings before knowledge is lost. |
| [`acceptance-testing`](skills/acceptance-testing/SKILL.md) | preparing pre-production acceptance plans and written Go/No-go sign-off. |
| [`discovery-first`](skills/discovery-first/SKILL.md) | handling large or ambiguous requests before designing or implementing. |
| [`backup-before-risk`](skills/backup-before-risk/SKILL.md) | running risky migrations or infra changes with restorable backups and tested rollback. |
| [`windows-shell-safety`](skills/windows-shell-safety/SKILL.md) | passing complex quoting or remote commands safely across PowerShell 5.1 and Git Bash. |
| [`authorization-boundaries`](skills/authorization-boundaries/SKILL.md) | checking explicit per-action, per-scope approval before deploying, deleting or writing to trackers. |

```bash
bash scripts/install-skills.sh --list                                 # see what is available
bash scripts/install-skills.sh --target /my-project --tool claude     # or cursor, copilot, windsurf...
bash scripts/install-skills.sh --target /my-project --tool all        # if the team uses several tools
```

## Architecture patterns

Each pattern was born from a real incident and declares its scope in its first line.

| Area | Patterns |
|---|---|
| **Security and change control** | [`secrets-management`](docs/03_architecture_patterns/secrets-management.md) · [`destructive-action-confirmation`](docs/03_architecture_patterns/destructive-action-confirmation.md) · [`rbac-cascade`](docs/03_architecture_patterns/rbac-cascade.md) · [`audit-logging`](docs/03_architecture_patterns/audit-logging.md) · [`sandbox-mode-safety`](docs/03_architecture_patterns/sandbox-mode-safety.md) · [`incident-log-pattern`](docs/03_architecture_patterns/incident-log-pattern.md) |
| **Documentation and memory for AIs** | [`ai-knowledge-base-verification`](docs/03_architecture_patterns/ai-knowledge-base-verification.md) · [`verify-external-assumptions`](docs/03_architecture_patterns/verify-external-assumptions.md) · [`universal-multi-ai-setup`](docs/03_architecture_patterns/universal-multi-ai-setup.md) · [`skills-and-triggers`](docs/03_architecture_patterns/skills-and-triggers.md) · [`resumable-agent-workflows`](docs/03_architecture_patterns/resumable-agent-workflows.md) · [`requirements-to-task-pipeline`](docs/03_architecture_patterns/requirements-to-task-pipeline.md) · [`encoding-and-text-hygiene`](docs/03_architecture_patterns/encoding-and-text-hygiene.md) |
| **Data, infrastructure and deployment** | [`tolerant-migrations`](docs/03_architecture_patterns/tolerant-migrations.md) · [`branch-per-environment-config`](docs/03_architecture_patterns/branch-per-environment-config.md) · [`proxy-dns-cache-invalidation`](docs/03_architecture_patterns/proxy-dns-cache-invalidation.md) · [`multi-repo-orchestrator`](docs/03_architecture_patterns/multi-repo-orchestrator.md) · [`orm-serialization-safety`](docs/03_architecture_patterns/orm-serialization-safety.md) · [`batch-file-validation`](docs/03_architecture_patterns/batch-file-validation.md) · [`authenticated-media-and-bridge-sync`](docs/03_architecture_patterns/authenticated-media-and-bridge-sync.md) · [`desktop-packaging-and-os-hygiene`](docs/03_architecture_patterns/desktop-packaging-and-os-hygiene.md) |
| **Frontend** (only if you have a UI/SPA) | [`zero-routing-frontend`](docs/03_architecture_patterns/zero-routing-frontend.md) · [`strict-ui-layout-boundaries`](docs/03_architecture_patterns/strict-ui-layout-boundaries.md) · [`standardized-loading-framework`](docs/03_architecture_patterns/standardized-loading-framework.md) · [`centralized-api-interceptors`](docs/03_architecture_patterns/centralized-api-interceptors.md) · [`human-crafted-ui-and-plain-copy`](docs/03_architecture_patterns/human-crafted-ui-and-plain-copy.md) · [`ui-design-rules-as-code`](docs/03_architecture_patterns/ui-design-rules-as-code.md) |

[`docs/03_architecture_patterns/`](docs/03_architecture_patterns) contains **51 patterns in total**, also covering ratchet linter baselines, silent failures, `status: 0` save verification, deployment hazards, session security and Windows shell pitfalls.

## Workflows and reference

- **23 operational workflows** ([`docs/04_workflows/README.md`](docs/04_workflows/README.md)): discovery stage, traceable change flow, PR review & merge, release promotion, read-only production incident diagnosis, UI parity testing, equivalence testing, backup/rollback and sprint control.
- **Reference knowledge** (`docs/05_reference/`): [`incident-catalog.md`](docs/05_reference/incident-catalog.md) (292 anonymized real incidents across 12 themes), [`lessons-by-theme.md`](docs/05_reference/lessons-by-theme.md) and [`glossary.md`](docs/05_reference/glossary.md).

## Does it work with a local or small model?

Yes, without lowering the quality of the deliverable. The framework has three kinds of component and **only one degrades with model size**: the **scripts** are deterministic (a 7B model running `safety-check` gets the exact same result as a frontier model), the **templates** barely degrade, and **judgment** degrades a lot.

The strategy is therefore to move work from the model into structure: one step per turn with a completion criterion that a command can verify, minimal targeted context, templates instead of free-form writing, and external verification after each step. The full guide — what to expect from a 7B / 14B / 30B model, the degradation ladder and what to **never** delegate — is in [`docs/00_philosophy/working-with-small-models.md`](docs/00_philosophy/working-with-small-models.md).

The recommended setup is hybrid: a large model decomposes and reviews, a local model executes, and the scripts verify. The `small-model-handoff` skill produces that plan in the right format.

## Where this comes from

It was distilled from real experience in three systems of very different scale, stack and problem space. The cases are published **anonymized** — no system, customer, sector, infrastructure or internal identifiers — because the only reusable part is the mechanism of the incident and the rule that came out of it.

1. **Case A — internal admin console** (Python backend + SPA on containers behind a reverse proxy): deployment-safety patterns, incident catalog, granular RBAC and scripts with no external-CLI dependency. See [`examples/case-study-admin-console.md`](examples/case-study-admin-console.md) and its [operations addendum](examples/case-study-admin-console-addendum.md).
2. **Case B — multi-repo ecosystem in a regulated sector** (MVC backend + SPA + two reporting engines, half a dozen independent repos): the two-level verifiable knowledge base, per-environment configuration, the instant mental map, persistent memory across sessions and the formal requirements-to-tasks pipeline. See [`examples/case-study-multi-repo-ecosystem.md`](examples/case-study-multi-repo-ecosystem.md).
3. **Case C — batch validation and routing engine** (console app on a compiled runtime, with concurrency between instances): strict sandbox isolation, verification of external assumptions, batch validation with optimistic locking and multi-agent synchronization. See [`examples/case-study-batch-engine.md`](examples/case-study-batch-engine.md).
4. **Case D — multi-repo environment promotion** (environment branches, protected branch policies, releases and chain hotfixes): release promotion, PR review/merge and sprint control workflows. See [`examples/case-study-environment-promotion-ecosystem.md`](examples/case-study-environment-promotion-ecosystem.md).
5. **Case E — UI framework migration with comparative testing** (dual versions validated against real data): measured UI parity, read-only production diagnosis and equivalence testing. See [`examples/case-study-ui-framework-migration.md`](examples/case-study-ui-framework-migration.md).

A fourth case, [`examples/case-study-self-audit.md`](examples/case-study-self-audit.md), documents how the framework audited itself.

## How to consume this repo

The framework is **not installed and not added as a dependency**. There are three valid ways to use it:

| Mode | How | When it fits |
|---|---|---|
| **Copy** (recommended) | Clone this repo separately and copy `AGENT_GUIDE.md`, `scripts/` and `docs/02_governance_templates/` into your project. Your copy evolves with your project. | The normal case. Each project adapts the rules to its reality. |
| **Submodule** | `git submodule add <url> .llm-framework` and reference the patterns without copying them. | You want framework updates without re-copying. |
| **Reference** | You copy nothing; you read it and write your own rules inspired by the patterns. | Small or exploratory projects. |

## Scope, requirements and quality

**Scope.** The framework was distilled from web and console projects, and some patterns are **conditional on the application type**. The frontend patterns (`zero-routing-frontend`, `strict-ui-layout-boundaries`, `standardized-loading-framework`, `centralized-api-interceptors`) only apply if your project has an SPA. If it is a CLI, a backend service, a library or a mobile app, ignore them — and delete the matching items from your `AGENT_GUIDE.md` checklist instead of leaving them as rules that do not apply. Each pattern declares its scope in its first line.

**Requirements.**

- **PowerShell 5.1+** (Windows) or **Bash 4+** (Linux/macOS/WSL) — every script exists in both flavors.
- **git** on the `PATH`.
- **Python 3.8+** (stdlib only) for `file-map.py`, `patchlib.py`, `ratchet.py`, plus `python3` & `curl` for `.sh` PR/ship and encoding cleanup scripts.
- Optional: the `gh` CLI. Without it, `git-provider-pr` uses the REST API directly.

**Quality.** The framework applies to itself what it preaches: [continuous integration](.github/workflows/ci.yml) runs on every change its own `safety-check` and its anti-drift validator for `file:line` citations (in Bash and in Windows PowerShell 5.1), requires every script to have its `.ps1`/`.sh` twin, requires `.ps1` files to be pure ASCII and checks that no relative documentation link is broken.

## Contributing

Issues and pull requests are welcome. The most valuable contribution is a **pattern with evidence**: a real incident, its root cause and the rule that prevents it. Read [`CONTRIBUTING.md`](CONTRIBUTING.md) first; for vulnerabilities, see [`SECURITY.md`](SECURITY.md).

## License

MIT — see [`LICENSE`](LICENSE).
