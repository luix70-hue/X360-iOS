# Development roadmap

This roadmap separates foundational experiments from the much larger work required for compatibility.

## Stage 1 — project foundation

- [x] Swift package and test target
- [x] Basic 64-bit PowerPC register-state model
- [x] Bounds-checked, big-endian guest memory helpers
- [x] Initial unit tests
- [ ] Continuous integration on macOS

## Stage 2 — CPU research

- [ ] Document the relevant PowerPC instruction subsets and Xbox 360-specific differences
- [ ] Define an instruction representation and decoder tests
- [ ] Implement a small, independently tested set of integer instructions
- [ ] Add condition-register and branch behavior tests
- [ ] Research accurate exception and memory-ordering behavior

## Stage 3 — system model

- [ ] Define guest address-space regions and memory mapping
- [ ] Model basic device interfaces without pretending they are functional hardware
- [ ] Research thread scheduling and timing requirements

## Stage 4 — graphics and audio research

- [ ] Document the GPU command model and graphics translation challenges
- [ ] Design a host-independent graphics interface
- [ ] Document audio processing and synchronization requirements

## Stage 5 — application shell

- [ ] Create an iOS user interface for project status and configuration
- [ ] Add a legally sourced homebrew test workflow
- [ ] Investigate a signed iOS build pipeline

## Reality checks

A complete Xbox 360 emulator is a major systems-engineering project. Passing the early unit tests only verifies small helper components; it does not demonstrate CPU compatibility, boot capability, or game compatibility. Performance on iPhone 12 must be measured rather than assumed.
