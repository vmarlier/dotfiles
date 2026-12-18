# Workstation versions

[`.tool-versions`](.tool-versions) declares this workstation's defaults.
[The installer](../install.sh) links it to `~/.tool-versions`. Editing
the linked file changes global defaults, not just this checkout.

- A version pin requires a matching plugin URL in the installer. Apply
  registers missing plugins and installs each pin from the home directory.
- `system` is a [passthrough](https://asdf-vm.com/manage/configuration.html),
  not a second installation. The installer skips these entries. Existing
  shims can find the first non-asdf executable on `PATH` instead of failing
  for lack of a version. The intended provider is
  [Homebrew](../docs/workstation.md#package-ownership).
- Keep project-specific overrides in the project. A clean workstation
  may still need the corresponding asdf plugin and version for that project.
