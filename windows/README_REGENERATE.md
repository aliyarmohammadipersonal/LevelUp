# Windows desktop target — not included

Same reasoning as `linux/`: the Windows target needs generated
`CMakeLists.txt` and Visual Studio plumbing (`runner/` C++ files) that
Flutter's tooling produces itself.

To add it for real, run this once from the project root with the Flutter SDK
installed on Windows:

```bash
flutter create --platforms=windows .
```
