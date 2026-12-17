# Workstation versions

[`.tool-versions`](.tool-versions) declares this workstation's defaults.
[The installer](../install.sh) links it to `~/.tool-versions`, registers
plugins and runs `asdf install` from the home directory. There is no separate
`tool-versions` file. Editing the linked file changes global defaults, not
just this checkout.

Keep project-specific pins in the relevant project. See the
[workstation map](../docs/workstation.md) before changing tool ownership.
