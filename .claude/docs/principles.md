# Critical Principles

**Navigation**: [← Back to CLAUDE.md](../CLAUDE.md) | [Quality Standards →](quality-standards.md)

---

These principles are **non-negotiable** and must be followed without exception:

## 1. Use Project Scripts, Not Direct Tools

Always invoke tools through `./scripts/*` instead of directly.

**Why**: Scripts ensure consistent configuration across local development and CI.

| Task | ❌ NEVER | ✅ ALWAYS |
|------|----------|-----------|
| Format code | `swift-format` | `./scripts/format.sh` |
| Run tests | `swift test` | `./scripts/test.sh` |
| Lint code | `swiftlint` | `./scripts/lint.sh` |
| All checks | *(run each tool)* | `./scripts/check-all.sh` |

See [Tool Usage](tools.md) for the complete list.

---

## 2. DRY Principle - Single Source of Truth

Never duplicate content. Always reference the canonical source.

**Examples**:
- ✅ Workflow documentation → `/docs/workflows/` (single source)
- ✅ Other files → Link to workflow docs
- ❌ Copy workflow steps into multiple files

**Why**: Duplicated docs get out of sync, causing confusion and errors.

---

## 3. No Shortcuts - Fix Root Causes

Never bypass quality checks or suppress errors without justification.

**Forbidden Shortcuts**:
- ❌ Commenting out failing tests
- ❌ Adding `# noqa` without issue reference
- ❌ Lowering quality thresholds to pass builds
- ❌ Using `git commit --no-verify` to skip pre-commit
- ❌ Deleting code to reduce complexity metrics

**Required Approach**:
- ✅ Fix the failing test and file an issue if the cause is bigger than this change
- ✅ Refactor code to pass linting (or justify with issue: `# noqa  # Issue #N: reason`)
- ✅ Write tests to reach 90% coverage
- ✅ Always run pre-commit checks
- ✅ Refactor complex functions into smaller ones

See [Troubleshooting](troubleshooting.md) for detailed examples.

---

## 4. Stay Green - Never Request Review with Failing Checks

Follow the gates in [Workflow](workflow.md).

**The Rule**:
- 🚫 **NEVER** create PR while CI is red
- 🚫 **NEVER** request review with failing checks
- 🚫 **NEVER** merge without LGTM

**The Process**:
1. Gate 1: Local checks pass (`./scripts/check-all.sh` → exit 0)
2. Gate 2: CI pipeline green (all jobs ✅)
3. Gate 3: Each new rule has a test that fails when the rule is broken
4. Gate 4: Code review LGTM

See [Workflow](workflow.md) for complete documentation.

---

## 5. Quality First - Meet MAXIMUM QUALITY Standards

Quality thresholds are immutable. Meet them, don't lower them.

**Standards**:
- Test Coverage of GoblinCore: ≥90%
- Cyclomatic Complexity: ≤10 per function
- SwiftLint and swift-format: no warnings

**When code doesn't meet standards**:
- ❌ Lower `THRESHOLD` in `scripts/test.sh`
- ✅ Write more tests, refactor code, improve quality

See [Quality Standards](quality-standards.md) for enforcement mechanisms.

---

## 6. Operate from Project Root

Use relative paths from project root. Never `cd` into subdirectories.

**Why**: Ensures commands work in any environment (local, CI, scripts).

**Examples**:
- ✅ `./scripts/test.sh --coverage`
- ❌ `cd Sources/GoblinCore && swift test`

**CI Note**: CI always runs from project root. Commands that use `cd` will break in CI.

---

## 7. Verify Before Commit

Run `./scripts/check-all.sh` before every commit. Only commit if exit code is 0.

**Pre-Commit Checklist**:
- [ ] `./scripts/check-all.sh` passes (exit 0)
- [ ] All new functions have tests
- [ ] Coverage ≥90% maintained
- [ ] No failing tests
- [ ] Conventional commit message ready

See [Troubleshooting](troubleshooting.md) for the complete list.

---

**These principles are the foundation of MAXIMUM QUALITY ENGINEERING. Follow them without exception.**

---

**Navigation**: [← Back to CLAUDE.md](../CLAUDE.md) | [Quality Standards →](quality-standards.md)
