---
name: mermaiden
description: Deterministically generate mermaid diagrams (ER, flowchart, class, user journey, requirement, sequence, state) from free-form text or from a standardized JSON contract. Use when the user asks to draw, visualize, diagram, chart, or map a system, schema, flow, journey, state machine, sequence, or set of requirements; also use when another skill passes a mermaiden JSON payload. Triggers on "mermaid diagram", "ER diagram", "flowchart", "class diagram", "sequence diagram", "state diagram", "user journey", "requirement diagram", "data model diagram", "visualize this".
license: Apache-2.0
compatibility: Requires Node.js with npx (for @mermaid-js/mermaid-cli) and jq. Network access required on first run to fetch mermaid-cli. Platform-agnostic — works in Claude Code, Cursor, Codex, Cline, OpenCode, and any skills.sh-compatible host.
metadata:
  version: "1.0.0"
  author: "kiren@fantasymetals.com"
allowed-tools: Read Write Bash(npx:*) Bash(jq:*) Bash(bash:*) Bash(mkdir:*) Bash(ls:*) Bash(cat:*)
---

# mermaiden

Render 7 kinds of mermaid diagrams (ER, flowchart, class, journey, requirement, sequence, state) from either free-form text or a standardized JSON contract. The render itself is the determinism check: `@mermaid-js/mermaid-cli` exits non-zero on invalid syntax, so a successful render proves the source is valid mermaid.

## Workflow (8 steps, strictly in order)

### 1. Detect mode

- If the invocation supplies a path ending in `.json`, OR a string beginning with `{` → **JSON mode**. Skip to step 5.
- Else → **text mode**. Continue to step 2.

### 2. Gather context (text mode only)

- Read every file the user named.
- Re-read the active conversation for entities, processes, classes, personas, requirements, interactions, states.
- For each of the 7 kinds below, decide whether the source material contains enough information to draw a meaningful diagram. **If not, skip that kind. Do not fabricate.**

| Kind | Draw when the source describes... |
| --- | --- |
| `erDiagram` | data entities + relationships + attributes |
| `flowchart` | decision points, process steps, branches |
| `classDiagram` | types/classes, inheritance, methods, attributes |
| `journey` | a persona's stepwise experience with satisfaction levels |
| `requirementDiagram` | formal requirements, traceability, verification methods |
| `sequenceDiagram` | actors exchanging messages over time |
| `stateDiagram-v2` | states + transitions + events |

### 3. Draft mermaid source (text mode only)

For each retained kind, write the smallest viable mermaid source using the cheatsheet at the bottom of this file. **Copy the keyword and arrow style from the cheatsheet verbatim** — do not paraphrase from memory.

### 4. Emit `mermaiden-input.json` (text mode only)

Use the host's write tool to save a JSON file matching the contract in §JSON contract to the current working directory at `./mermaiden-input.json`. Echo the path back to the user.

### 5. Validate JSON

Run these `jq` checks against the input file. Halt with the exact failing predicate on any violation.

```bash
jq -e '.version == "1.0"'                                                                                    "$INPUT"
jq -e '.diagrams | type == "array" and length > 0'                                                           "$INPUT"
jq -e 'all(.diagrams[]; .id and .kind and .source)'                                                          "$INPUT"
jq -e '[.diagrams[].id] | length == (unique | length)'                                                       "$INPUT"
jq -e 'all(.diagrams[]; .kind | IN("erDiagram","flowchart","classDiagram","journey","requirementDiagram","sequenceDiagram","stateDiagram-v2"))' "$INPUT"
jq -e 'all(.diagrams[]; (.source | split("\n") | map(select(length>0))[0] | startswith(.kind)) // (.source | startswith(.kind)))' "$INPUT"
```

### 6. Render

Run exactly this command. **Do not invent flags. Do not change paths.**

```bash
bash "<SKILL_DIR>/scripts/render.sh" "<input.json>" "<output_dir>"
```

`<SKILL_DIR>` is the absolute path to the directory containing this `SKILL.md`. `<output_dir>` is optional; the script falls back to `.output_dir` in the JSON, then to `./mermaiden-out`.

### 7. Repair on fail

If `render.sh` exits non-zero:

1. Read stderr. Identify the offending diagram by its `id` (the script prints `render failed: <id>`).
2. Fix only that diagram's `source` field in the JSON (consult the cheatsheet again).
3. Re-run steps 5 and 6.
4. **Maximum 3 repair attempts per diagram.** On the 4th failure, surface the mermaid-cli error verbatim and stop. Do not silently downgrade.

### 8. Report

Print this exact format:

```
input: <abs path to input.json>
output:
  <id>  →  <output_dir>/<id>.svg
  ...
```

End.

## JSON contract

```json
{
  "version": "1.0",
  "output_dir": "./mermaiden-out",
  "diagrams": [
    {
      "id": "data-model",
      "kind": "erDiagram",
      "title": "Data Model",
      "source": "erDiagram\n    USER ||--o{ ORDER : places\n    USER {\n        int id PK\n        string email\n    }"
    }
  ]
}
```

Fields:

| Field | Required | Rules |
| --- | --- | --- |
| `version` | yes | Must equal `"1.0"`. |
| `output_dir` | no | Defaults to `./mermaiden-out`. |
| `diagrams` | yes | Array, ≥1 element. |
| `diagrams[].id` | yes | Kebab-case, unique. Becomes the filename stem. |
| `diagrams[].kind` | yes | One of the 7 allowed values listed in step 2. |
| `diagrams[].title` | no | Human-readable label. |
| `diagrams[].source` | yes | Full mermaid source. First non-blank line must start with `kind`. |

## Mermaid cheatsheet (copy verbatim)

Each block is one canonical, minimal example. Source: official mermaid-js docs (`docs/syntax/<kind>.md` in github.com/mermaid-js/mermaid).

### erDiagram
```
erDiagram
    CUSTOMER ||--o{ ORDER : places
    ORDER ||--|{ LINE-ITEM : contains
    CUSTOMER }|..|{ DELIVERY-ADDRESS : uses
```
Cardinality glyphs: `|o` zero-or-one, `||` exactly-one, `}o` zero-or-many, `}|` one-or-many. `--` identifying, `..` non-identifying.

### flowchart
```
flowchart TD
    A[Start] --> B{Decision}
    B -->|Yes| C[Done]
    B -->|No| D[Retry]
```
Direction: `TD`/`TB`/`LR`/`RL`/`BT`. Shapes: `[rect]`, `(round)`, `{diamond}`, `([stadium])`. Arrows: `-->`, `-.->`, `==>`.

### classDiagram
```
classDiagram
    class Animal {
      +int age
      +mate()
    }
    Animal <|-- Dog
```
Relations: `<|--` inheritance, `*--` composition, `o--` aggregation, `-->` association, `..>` dependency, `..|>` realization.

### journey
```
journey
    title My working day
    section Go to work
      Make tea: 5: Me
      Go upstairs: 3: Me
      Do work: 1: Me, Cat
```
Score is `1..5` (1 = bad, 5 = great). Actors are comma-separated.

### requirementDiagram
```
requirementDiagram

requirement test_req {
    id: 1
    text: the test text.
    risk: high
    verifymethod: test
}

element test_entity {
    type: simulation
}

test_entity - satisfies -> test_req
```
`risk`: `low`/`medium`/`high`. `verifymethod`: `analysis`/`inspection`/`test`/`demonstration`. Relations: `contains`, `copies`, `derives`, `satisfies`, `verifies`, `refines`, `traces`.

### sequenceDiagram
```
sequenceDiagram
    Alice->>John: Hello John, how are you?
    John-->>Alice: Great!
    Alice-)John: See you later!
```
Arrows: `->>` solid arrow, `-->>` dashed arrow, `-)` async open. Blocks: `loop`/`alt`/`opt`/`par`/`critical` … `end`.

### stateDiagram-v2
```
stateDiagram-v2
    [*] --> Still
    Still --> [*]
    Still --> Moving
    Moving --> Still
    Moving --> Crash
    Crash --> [*]
```
`[*]` marks start/end. Composite states: `state Name { ... }`. Choice/fork: `<<choice>>`, `<<fork>>`, `<<join>>`.

## Gotchas

- **Don't ship a `.kind` value of `state` or `stateDiagram`** — mermaid only recognizes `stateDiagram-v2` (the v1 syntax was deprecated).
- **`requirementDiagram` block needs a blank line** between the type declaration line and the first `requirement` block, or mermaid-cli rejects it.
- **`journey` scores must be integers 1–5.** Floats or out-of-range values render but produce wrong-looking diagrams.
- **`flowchart` node IDs cannot contain spaces.** Put labels in `[brackets]`, not in the ID.
- **`mmdc` is not on PATH on most machines.** Always invoke via `npx -y -p @mermaid-js/mermaid-cli mmdc` (the render script already does this).
- **First run downloads Chromium.** The first `render.sh` call may take 30–60s while npx fetches `@mermaid-js/mermaid-cli`.
