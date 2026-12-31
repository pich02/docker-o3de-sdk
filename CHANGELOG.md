# Changelog

All notable changes to this project will be documented in this file.

## [v1.0.2] - 2026-12-31

### Added
- `clang-tidy-18` in the image toolchain.

## [v1.0.1] - 2026-12-31

### Changed
- Documented release process rules in `AGENTS.md`: every tag must be accompanied by a Forgejo release and a `CHANGELOG.md` update following Keep a Changelog 1.1.0.

## [v1.0.0] - 2026-12-30

### Added
- Initial O3DE SDK Docker image (`Dockerfile`): Ubuntu 24.04 base, O3DE SDK 26.10.0 (SHA256-verified download), clang-18/lld-18 toolchain, cmake/ninja/ccache, O3DE Python runtime, and Vulkan/X11/Wayland/Xvfb build dependencies.
- Forgejo Actions workflow (`.forgejo/workflows/build-image.yml`) to build the image and push to Docker Hub on git tag only (manual dispatch builds without pushing).
- Documentation: `README.md` (usage, CI example, NVIDIA GPU/headless example) and `AGENTS.md` (repo rules/gotchas).
