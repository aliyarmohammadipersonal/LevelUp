# macOS desktop target — not included

Same reasoning as `linux/`: the macOS target needs a generated
`Runner.xcodeproj` (Xcode project file) and `Podfile`, which are fragile,
tool-generated formats that can't be safely hand-authored without Xcode to
validate them.

To add it for real, run this once from the project root with the Flutter SDK
installed on a Mac:

```bash
flutter create --platforms=macos .
```
