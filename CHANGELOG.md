# Changelog

## Current Session Changes

### UI consolidation: single-window Paint-style layout

- Consolidated the previously separate floating toolbox into the document window so the app behaves more like MS Paint.
- Updated [`English.lproj/MyDocument.xib`](/Users/leo/Library/CloudStorage/OneDrive-Personal/Documents/paintbrush2-2.1-svn-https/English.lproj/MyDocument.xib) to add:
  - a fixed `72px` left sidebar container for tools
  - a `1px` vertical separator
  - a canvas scroll view shifted to the right of the sidebar
- Increased the document window's initial size and minimum size to support the embedded toolbox layout.

### Toolbox embedding and floating panel removal

- Updated [`SWDocument.h`](/Users/leo/Library/CloudStorage/OneDrive-Personal/Documents/paintbrush2-2.1-svn-https/SWDocument.h) and [`SWDocument.m`](/Users/leo/Library/CloudStorage/OneDrive-Personal/Documents/paintbrush2-2.1-svn-https/SWDocument.m) to:
  - add `toolboxContainerView`
  - embed the shared toolbox view into the active document window
  - re-embed the toolbox when a document window becomes key
  - account for the embedded sidebar width when sizing the window
- Updated [`SWToolboxController.h`](/Users/leo/Library/CloudStorage/OneDrive-Personal/Documents/paintbrush2-2.1-svn-https/SWToolboxController.h) and [`SWToolboxController.m`](/Users/leo/Library/CloudStorage/OneDrive-Personal/Documents/paintbrush2-2.1-svn-https/SWToolboxController.m) to:
  - keep a direct reference to the toolbox root view
  - expose `toolboxRootView`
  - normalize layout against the embedded root view instead of the floating panel window
  - stop resizing a standalone toolbox window when tools change
  - hide the old toolbox panel window after nib load
- Updated [`SWToolboxPanel.m`](/Users/leo/Library/CloudStorage/OneDrive-Personal/Documents/paintbrush2-2.1-svn-https/SWToolboxPanel.m) to block the old toolbox panel from appearing as a floating window.
- Updated [`SWAppController.m`](/Users/leo/Library/CloudStorage/OneDrive-Personal/Documents/paintbrush2-2.1-svn-https/SWAppController.m) so the toolbox is initialized for embedding but no longer shown as a separate window. The `showToolboxPanel:` action is now effectively a no-op.

### Input and window behavior updates

- Updated [`SWPaintView.m`](/Users/leo/Library/CloudStorage/OneDrive-Personal/Documents/paintbrush2-2.1-svn-https/SWPaintView.m) so key events are forwarded to the embedded toolbox root view instead of the old floating panel content view.
- Preserved multi-document behavior by moving the shared toolbox view into whichever document window is active, while leaving the reserved sidebar area in document windows.

### New document defaults

- Updated [`SWAppController.m`](/Users/leo/Library/CloudStorage/OneDrive-Personal/Documents/paintbrush2-2.1-svn-https/SWAppController.m) to register `1920x1080` as the default new-document size.
- Updated [`SWDocument.m`](/Users/leo/Library/CloudStorage/OneDrive-Personal/Documents/paintbrush2-2.1-svn-https/SWDocument.m) so new blank documents:
  - open without showing the size popup
  - create a blank canvas directly at `1920x1080`
  - ignore older saved size-sheet values during startup
- Updated [`SWDocument.m`](/Users/leo/Library/CloudStorage/OneDrive-Personal/Documents/paintbrush2-2.1-svn-https/SWDocument.m) so startup zoom is set to `25%`.

### Validation performed

- Rebuilt the app successfully with:

```sh
xcodebuild -project Paintbrush2.xcodeproj -scheme Paintbrush -configuration Debug -derivedDataPath .codex-derived build
```

- Launched the built app from:

`/Users/leo/Library/CloudStorage/OneDrive-Personal/Documents/paintbrush2-2.1-svn-https/.codex-derived/Build/Products/Debug/Paintbrush.app`

- Verified interactively that:
  - the default canvas size is `1920x1080`
  - the default zoom is `25%`
  - the startup size popup no longer appears

### Notes

- During testing, LaunchServices and sandbox quirks made some automated launch probing unreliable, but the final interactive verification confirmed the requested startup behavior.
