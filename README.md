# MarkdownDrop

> **Native macOS drag-and-drop document converter to clean Markdown with on-device Apple Vision OCR.**  
> Crafted by **[Atelier Minuit](https://github.com/AtelierMinuit)**.

---

## Overview

**MarkdownDrop** is a lightweight, local-first utility for macOS designed for writers, researchers, and developers. Simply drag and drop documents or images from Finder to automatically parse and convert them into structured, clean Markdown.

All processing runs **100% on-device** using Apple native frameworks (`Vision`, `PDFKit`, `SwiftUI`), guaranteeing zero data leakage, zero telemetry, and maximum speed on Apple Silicon.

---

## Key Features

- **Drag-and-Drop Workflow:** Drop files directly into the window or onto the dock icon.
- **On-Device OCR Engine:** Powered by Apple's `Vision` framework for rapid, accurate text recognition on PNG, JPG, HEIC, TIFF, and scanned documents.
- **Multi-Format Document Parsing:**
  - `PDF` (Structure & text extraction via `PDFKit`)
  - `DOCX` (Office Open XML semantic parser)
  - `HTML` (Headings, lists, code blocks & typography extraction)
  - `TXT` (Plain text normalization)
  - `Images` (PNG, JPG, HEIC, TIFF, BMP, WebP with OCR)
- **Instant Actions:** One-click copy to clipboard or direct export to `.md` files.
- **Local-First & Private:** No network requests, no external dependencies, zero analytics.
- **Swift Concurrency:** Fully asynchronous processing with non-blocking UI.

---

## Technical Specifications

| Parameter | Specification |
|---|---|
| **Architecture** | Apple Silicon (`arm64`) & Intel (`x86_64`) |
| **Minimum OS** | macOS 13.0 (Ventura) or later (Optimized for Sonoma & Sequoia) |
| **Language & Frameworks** | Swift 5.9+, SwiftUI, Vision Framework, PDFKit, UniformTypeIdentifiers |
| **Build System** | Swift Package Manager (`swift build`) / Xcode |

---

## Quick Start & Build

The complete source code and Swift package reside inside [`Apps/MarkdownDrop`](Apps/MarkdownDrop):

```bash
# Build using Swift Package Manager
cd Apps/MarkdownDrop
swift build -c release

# Run tests
swift test

# Open in Xcode
xed Apps/MarkdownDrop
```

---

## Project Structure

```
MarkdownDrop/
├── Apps/
│   └── MarkdownDrop/
│       ├── Sources/          # App entrypoint, Views, ViewModels, Parsers
│       ├── Tests/            # Unit test suite & fixtures
│       ├── Package.swift     # Swift Package Manager manifest
│       └── README.md         # Extended technical documentation
└── README.md                 # Atelier Minuit repository overview
```

---

## License & Atelier Minuit

Crafted with care by **[Atelier Minuit](https://github.com/AtelierMinuit)**.  
Licensed under the [MIT License](https://opensource.org/licenses/MIT).
