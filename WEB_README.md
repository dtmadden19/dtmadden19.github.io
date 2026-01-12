# Web Support Setup

This app supports running on the web, but requires some additional setup for the database.

## Current Status

- ✅ Web platform enabled
- ✅ `sqlite3.wasm` downloaded
- ⚠️ `drift_worker.dart.js` needs to be downloaded manually

## Setup Instructions

### Option 1: Production Build (Recommended)

For the best experience, build for production and serve with a proper web server:

```bash
flutter build web
```

Then serve the `build/web` directory with a web server that correctly serves WASM files with the `application/wasm` MIME type.

### Option 2: Development with Dev Server

For development with `flutter run -d chrome`, you need to:

1. Download `drift_worker.dart.js` from:
   - https://github.com/simolus3/drift/releases
   - Or check the Drift package documentation

2. Place it in the `web/` directory

3. Note: Flutter's dev server may have issues serving WASM files with the correct MIME type. If you encounter errors, use Option 1 instead.

## Files Required in `web/` Directory

- `sqlite3.wasm` ✅ (already downloaded)
- `drift_worker.dart.js` ⚠️ (needs to be downloaded)

## Troubleshooting

If you see MIME type errors, ensure your web server serves `.wasm` files with `Content-Type: application/wasm`.

For development, consider using `flutter build web` and serving the built files instead of using `flutter run -d chrome`.
