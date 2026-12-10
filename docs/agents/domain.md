# Domain docs

How agents consume this repository's domain documentation.

## Read before exploring

- `GLOSSARY.md` at the repository root. Single-context layout: one glossary.
- `docs/adr/`: read the decisions that touch the area being changed.

Missing files are not an error. The `domain-modeling` skill creates them when
a term or decision is actually settled.

## Layout

```
/
├── GLOSSARY.md
├── docs/adr/0001-*.md
└── src/
```

New projects may adopt multi-context layout by adding `GLOSSARY-MAP.md` that
points at one `GLOSSARY.md` per bounded context, then recording the switch
here and in the project's `AGENTS.md`.

## Use the glossary's words

Issue titles, test names, proposals and commits use the glossary's terms. If a
needed concept is absent, either the language is wrong or there is a real gap
to note for `domain-modeling`.

## Flag conflicts

If a change contradicts an ADR, say so in the output; never override silently.
