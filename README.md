# FinanceFlow 1.02

Local-only Flutter testing build for the FinanceFlow app.

## Testing Notes

- No Firebase or cloud sync is used.
- Email verification is disabled for testing.
- User accounts and finance data are stored locally on the device with `SharedPreferences`.
- Email sending is disabled; invoice sharing uses the platform share sheet.

## Run

```bash
flutter pub get
flutter run
```

## Verify

```bash
flutter analyze
flutter test
flutter build web
```

## User Journey Source

The maintained journey document is:

`finance_flow_design_and_mockups/diagrams/userjourney.docx`
