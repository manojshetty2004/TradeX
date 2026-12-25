# Tradex app

## Run the app with plan generation

From the repository root, start the API and all four agents in one terminal:

```bash
./scripts/start_local_backend.sh
```

The first run creates a root `.venv` and installs the backend requirements. Keep
the script running while using the app. It writes service logs to
`$TMPDIR/tradex-backend-logs` (usually `/tmp/tradex-backend-logs`).

In a second terminal, run Flutter:

```bash
cd frontend/app
flutter run
```

The default API address works with the iOS simulator and Android emulator. For
Flutter web, use the allowed local origin:

```bash
flutter run -d chrome --web-port 8080
```

For a physical Android device, set
`TRADEX_API_BASE_URL` to the computer's LAN address and port 8000, for example:

```bash
flutter run --dart-define=TRADEX_API_BASE_URL=http://192.168.1.10:8000
```

The device and computer must be on the same network. For deployed apps, use an
HTTPS API URL.
