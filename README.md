# Folio PDF Editor (Windows)

Free, lightweight PDF editor. Edit text, annotate, sign, fill forms, organize pages, merge, split, compress. Works offline; files never leave the PC.

Tauri v2 shell around a single-file web app in `ui/`.

## Build with GitHub Actions
1. Push this repo to GitHub.
2. Settings > Secrets and variables > Actions > **Variables**: add `MSIX_IDENTITY_NAME`, `MSIX_PUBLISHER`, `MSIX_PUBLISHER_DISPLAY`, copied exactly from Partner Center > Product identity.
3. Actions > "Windows installers" > Run workflow (or push a `v*` tag to also create a Release).
4. Download `Folio-PDF-Editor-Setup` (.exe installer) and `Folio-MSIX` (.msix for the Store; unsigned on purpose, Microsoft signs it).

## New version
`python3 store/bump-version.py 0.2.0`, commit, push, run the workflow. Every Store upload needs a higher version.

## Local development
`npm install` then `npx tauri dev` (needs Rust and the Tauri prerequisites for your OS).
"# Folio-Free-PDF-Editor-msix" 
