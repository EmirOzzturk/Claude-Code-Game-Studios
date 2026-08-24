# Skill Test Spec: /vertical-slice

## Skill Summary

`/vertical-slice` validates whether the complete game loop can be built at
representative production quality before the project commits to Production. It
reads the approved design and architecture context, defines a narrow slice,
requires user confirmation before implementation, records playtest evidence,
and ends with a `PROCEED`, `PIVOT`, or `KILL` verdict.

## Codex Static Assertions

- [ ] Has `name` and `description` in Codex frontmatter
- [ ] Has a `> **Usage:**` banner using `$vertical-slice`
- [ ] Has at least two phase headings
- [ ] Contains `PROCEED`, `PIVOT`, and `KILL` verdict keywords
- [ ] Asks for approval before creating the slice or report files
- [ ] Has a next-step handoff after the verdict

## Test Cases

### Case 1: Missing prerequisites — blocked without writes

**Fixture:**
- `design/gdd/game-concept.md` is missing
- `docs/architecture/architecture.md` is missing

**Input:** `$vertical-slice`

**Expected behavior:**
1. The skill reports the missing prerequisites.
2. It does not create a prototype directory or modify session state.
3. It recommends completing the design and architecture phases first.
4. The verdict is `BLOCKED`.

**Assertions:**
- [ ] Missing prerequisites are named explicitly
- [ ] No files are written
- [ ] The next step points to the missing upstream workflow
- [ ] The verdict is `BLOCKED`

### Case 2: Ready slice — scope approval precedes implementation

**Fixture:**
- GDDs, architecture, control manifest, and UX specifications exist
- `production/review-mode.txt` contains `lean`
- No existing vertical slice exists for `ashen-ruins`

**Input:** `$vertical-slice --review lean`

**Expected behavior:**
1. The skill defines a falsifiable validation question and a 3–5 minute loop.
2. It presents systems, quality bar, time limit, and acceptance criteria.
3. It asks for confirmation before writing `production/session-state/active.md`
   or `prototypes/ashen-ruins-vertical-slice/`.
4. After approval, it builds only the agreed slice and records progress.

**Assertions:**
- [ ] Scope and validation question are presented before implementation
- [ ] User approval is requested before any file write
- [ ] Slice files remain under `prototypes/`
- [ ] The session checkpoint contains the agreed validation context

### Case 3: Playtest verdict — report follows evidence

**Fixture:**
- The slice is playable from start through resolution
- The user reports that the core fantasy is present but the production scope
  is too large for the available velocity

**Input:** Continue the active `$vertical-slice` run

**Expected behavior:**
1. The skill asks for concrete playtest and velocity observations.
2. It records the evidence before generating the report.
3. It recommends `PIVOT`, explains why, and asks before writing `REPORT.md`.
4. It hands off to revise the affected GDD/architecture scope and rerun the
   slice.

**Assertions:**
- [ ] Verdict is based on reported evidence, not assumption
- [ ] The report includes loop, feel, technical, and velocity findings
- [ ] The report write is approval-gated
- [ ] `PIVOT` includes a concrete next step

## Protocol Compliance

- [ ] Uses Codex `$vertical-slice` invocation syntax
- [ ] Presents scope before implementation
- [ ] Asks before writing session state, slice files, and the final report
- [ ] Keeps throwaway implementation isolated under `prototypes/`
- [ ] Records playtest evidence before issuing a verdict
- [ ] Ends with a recommended next action
