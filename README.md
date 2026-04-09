# Paintbrush 2.1 Modernized Working Copy

This repository is a locally modernized copy of the Paintbrush 2.1 branch from SourceForge SVN:

- Source branch: `https://svn.code.sf.net/p/paintbrush/code/Paintbrush2/branches/2.1`
- Original SVN revision used as base: `r165`

The goal of this copy is to make the project build and run on a current macOS/Xcode toolchain while preserving the original application behavior as closely as practical.

## Current Status

- Builds successfully with current Xcode command-line tools
- Launches successfully as a macOS app
- Toolbox UI has compatibility fixes applied for modern AppKit behavior

## Build

From the repository root:

```sh
xcodebuild -project Paintbrush2.xcodeproj -scheme Paintbrush -configuration Debug -derivedDataPath .build build
```

## Run

Launch the built app with either:

```sh
open .build/Build/Products/Debug/Paintbrush.app
```

or:

```sh
.build/Build/Products/Debug/Paintbrush.app/Contents/MacOS/Paintbrush
```

## Notes

- `.build/` is ignored and used as the local derived data output path.
- `.svn/` metadata is ignored for the GitHub copy.
- Some toolbox fixes are implemented as runtime compatibility workarounds because the original legacy nib/AppKit behavior does not map cleanly onto modern macOS rendering.

## Repository Intent

This repository is intended to be a practical working baseline for further cleanup and development, not a byte-for-byte archival mirror of the original SVN branch.