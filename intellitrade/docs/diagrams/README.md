# Diagram Generation

## Mermaid Diagrams

All diagrams are provided in `.mmd` format (Mermaid). GitHub automatically renders Mermaid diagrams in Markdown files.

## SVG Export (Optional)

To generate SVG versions of the diagrams, install `mermaid-cli`:

```bash
npm install -g @mermaid-js/mermaid-cli
```

Then generate SVGs:

```bash
mmdc -i architecture.mmd -o architecture.svg
mmdc -i runtime-sequence.mmd -o runtime-sequence.svg
mmdc -i components.mmd -o components.svg
```

The SVG files are optional - GitHub renders `.mmd` files directly in Markdown.

