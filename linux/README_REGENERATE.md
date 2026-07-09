# Linux desktop target — not included

This project ships Android, iOS, and Web scaffolding by hand because those files
(Gradle scripts, Info.plist, HTML) are plain text and safe to author manually.

The Linux desktop target relies on generated CMake build files
(`CMakeLists.txt`, `my_application.cc`, GTK plumbing) that Flutter's tooling
produces and checksums itself. Hand-writing these without a Linux/CMake
toolchain available to verify them would risk shipping a target that looks
present but silently fails to build — worse than not including it.

To add it for real, run this once from the project root with the Flutter SDK
installed:

```bash
flutter create --platforms=linux .
```

That regenerates this folder correctly around your existing `lib/` code —
nothing else in the project is touched.
