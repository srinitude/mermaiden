# mermaiden

[![skills.sh](https://skills.sh/b/srinitude/mermaiden)](https://skills.sh/srinitude/mermaiden)

Deterministically generate mermaid diagrams (ER, flowchart, class, journey, requirement, sequence, state) from free-form text or from a standardized JSON contract. Platform-agnostic — works in any [skills.sh](https://www.skills.sh)-compatible host (Claude Code, Cursor, Codex, Cline, OpenCode, ...).

## Install

```bash
npx skills add srinitude/mermaiden
```

## Modes

- **Manual** — invoke with free-form text or a path to a doc. The skill drafts mermaid source for every applicable diagram kind, writes `mermaiden-input.json` to the working directory, then renders each entry to `.svg`.
- **Sub-skill** — a caller passes a JSON path or inline JSON object matching the contract below. The skill skips drafting and goes straight to render.

## JSON contract

```json
{
  "version": "1.0",
  "output_dir": "./mermaiden-out",
  "diagrams": [
    { "id": "auth-flow", "kind": "flowchart", "source": "flowchart TD\n  A[Start] --> B[End]" }
  ]
}
```

`kind` is one of: `erDiagram`, `flowchart`, `classDiagram`, `journey`, `requirementDiagram`, `sequenceDiagram`, `stateDiagram-v2`. Each diagram produces `<output_dir>/<id>.mmd` and `<output_dir>/<id>.svg`. The render command is pinned (`npx -y -p @mermaid-js/mermaid-cli mmdc -q -i ... -o ...`) so two runs against the same JSON produce byte-identical `.mmd` files.

## Determinism

`@mermaid-js/mermaid-cli` exits non-zero on invalid syntax. A successful render is therefore proof that the source is valid mermaid. The skill auto-retries (up to 3 attempts per diagram) on syntax failures and only reports success when every requested diagram renders cleanly.

## Requires

Node.js with `npx` (the skill auto-fetches `@mermaid-js/mermaid-cli` on first run, ~30–60s) and `jq`.

## License

Apache-2.0
