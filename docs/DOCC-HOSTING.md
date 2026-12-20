# DocC hosting (GitHub Pages)

The DocC catalog already lives in
`Sources/SwiftNormalisation/SwiftNormalisation.docc`. Two hosting
routes, in order of effort:

## 1. Swift Package Index (no setup beyond listing)

Once the package is listed (see [SWIFT-PACKAGE-INDEX.md](SWIFT-PACKAGE-INDEX.md)),
SPI builds and hosts the documentation from the `.spi.yml`
`documentation_targets` declared in this repo, at
`https://swiftpackageindex.com/sloik/SwiftNormalisation/documentation/swiftnormalisation`.
Nothing else to maintain.

## 2. GitHub Pages (self-hosted)

The proposed workflow is `docs/ci/docc-pages.yml`. To activate:

1. Copy it to `.github/workflows/docc-pages.yml`.
2. In the repo settings, set **Pages → Build and deployment →
   Source** to **GitHub Actions**.
3. Push to `main` (or run the workflow manually). It builds the
   DocC archive with `xcodebuild docbuild` on macOS, transforms it
   for static hosting, and deploys to
   `https://sloik.github.io/SwiftNormalisation/documentation/swiftnormalisation/`.

No extra package dependency is needed: `xcodebuild docbuild` uses
the catalog as-is, so the library stays dependency-free. (The
`swift-docc-plugin` route would add a build dependency for the
same output.)
