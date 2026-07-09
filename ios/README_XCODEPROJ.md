# iOS: one file still needs regeneration

Everything customizable for iOS is included and wired to the LevelUp app:
`Info.plist`, `AppDelegate.swift`, `Podfile`, storyboards, and a full
AppIcon.appiconset generated from the app's blue palette.

The one thing NOT included by hand is `Runner.xcodeproj/project.pbxproj`
(plus the `.xcworkspace`/`.xcscheme` files). That's a large, order-sensitive,
tool-generated file format — hand-typing it without Xcode available to open
and validate it risks a project that looks complete but won't open in Xcode
or build correctly. That's a worse outcome than a clear one-line fix.

Run this once from the project root (needs a Mac with Xcode + Flutter SDK):

```bash
flutter create --platforms=ios .
```

This regenerates only the `.xcodeproj`/`.xcworkspace` around the files
already in this folder — it won't touch `lib/` or overwrite the
Info.plist/AppDelegate/Podfile already set up here unless you let it.
