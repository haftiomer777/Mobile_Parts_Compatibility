# بناء APK

## Codemagic

- ارفع هذا المجلد إلى GitHub.
- أضف التطبيق في Codemagic واختر `codemagic.yaml`.
- شغّل Workflow: `android-apk`.
- نزّل ملف APK من Artifacts عند نجاح البناء.

## Ubuntu

```bash
flutter doctor
flutter pub get
flutter analyze
flutter build apk --release
```

ملف APK:
`build/app/outputs/flutter-apk/app-release.apk`
