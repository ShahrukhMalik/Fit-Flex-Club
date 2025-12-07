# Android App Signing Setup

## Files Created

### 1. Keystore File
- **Location**: `android/fit-flex-club-release-key.jks`
- **Type**: Java KeyStore (JKS)
- **Validity**: 10,000 days (~27 years)
- **Key Algorithm**: RSA 2048-bit
- **Organization**: Fitblitz
- **Location**: Mumbai, Maharashtra, IN

### 2. Key Properties File
- **Location**: `android/key.properties`
- **Contains**: Keystore credentials and path

## Security Configuration

### Git Ignore
The following files are excluded from version control for security:
- `android/*.jks` (keystore files)
- `android/key.properties` (credentials)

### Credentials
- **Store Password**: fitblitz@123
- **Key Password**: fitblitz@123
- **Key Alias**: fit-flex-club

## Build Commands

### Release App Bundle (for Play Store)
```bash
flutter build appbundle
```

### Release APK (for direct distribution)
```bash
flutter build apk --release
```

## File Structure
```
android/
├── key.properties                    # Signing credentials (not in git)
├── fit-flex-club-release-key.jks     # Keystore file (not in git)
└── app/
    └── build.gradle                  # References key.properties
```

## Important Notes

1. **Backup the Keystore**: Store `fit-flex-club-release-key.jks` in a secure location. If lost, you cannot update your app on Play Store.

2. **Keep Credentials Safe**: Never commit `key.properties` or `.jks` files to version control.

3. **Multiple Signing Configs**: The current setup supports both debug and release builds.

4. **Play Store Requirements**: The app bundle format (.aab) is required for Play Store uploads.

## Troubleshooting

### Password Mismatch Error
If you get password errors, verify the passwords in `key.properties` match those used during keystore creation.

### File Not Found Error
Ensure the `storeFile` path in `key.properties` is correct relative to the `android/app` directory.

### Permission Issues
Make sure the keystore file has proper read permissions:
```bash
chmod 644 android/fit-flex-club-release-key.jks
```