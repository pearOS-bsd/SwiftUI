# Provenance

`Sources/` and `ours/Package.swift` are written by us (BSD-2-Clause).

The probe is built against, and never copies from, OpenSwiftUI:

| | |
|---|---|
| project | https://github.com/OpenSwiftUIProject/OpenSwiftUI |
| licence | MIT (Copyright (c) 2023-2025 Kyle-Ye) |
| commit evaluated | 28e7d6313b5c9795cf72c2081a740e491710f192 (version 0.27.0, 2026-12-15) |
| how used | fetched on the CI runner (`.github/workflows/openswiftui.yml`); nothing of it is stored in this repository |

Its dependencies (OpenAttributeGraph, Compute, OpenRenderBox, OpenCoreGraphics, OpenObservation, all OpenSwiftUIProject) are fetched by its own `Scripts/CI/*_setup.sh`.
The upstream project says it uses private Apple APIs and frameworks on Apple platforms; on macOS it links the real AttributeGraph (or Compute) and RenderBox from the system.
