# Swift Package Index listing

Preparation in this repo is done:

- `.spi.yml` declares documentation targets for iOS/macOS and a
  Linux Swift 6.2 build, so SPI shows compatibility and hosts docs.
- The package builds with no dependencies, has tagged releases
  (1.0.0, 1.1.0, 1.2.0) and a README — SPI's listing requirements.
- README carries the SPI badges (Swift versions, platforms); they
  light up once the package is listed.

To list it (one-time, owner action): open a PR against
[SwiftPackageIndex/PackageList](https://github.com/SwiftPackageIndex/PackageList)
adding `"https://github.com/sloik/SwiftNormalisation"` to
`packages.json` (keep the file sorted), or use the
[Add a Package](https://swiftpackageindex.com/add-a-package) form,
which opens that PR for you. SPI then builds every tagged version,
checks platform/Swift compatibility, and hosts the DocC
documentation (see [DOCC-HOSTING.md](DOCC-HOSTING.md)).
