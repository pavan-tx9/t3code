set -uo pipefail
ROOT=$PWD; OUT=$ROOT/out; T=$RUNNER_TEMP; mkdir -p "$OUT" "$T/Fixture.app/Contents/MacOS" "$T/home/userdata"
sw_vers | tee "$OUT/env.txt"; git -C "$ROOT" rev-parse HEAD | tee -a "$OUT/env.txt"
swiftc -O e2e/ev.swift -o "$T/ev" && swiftc -O e2e/fixture.swift -o "$T/Fixture.app/Contents/MacOS/Fixture" || exit 1
cat > "$T/Fixture.app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleExecutable</key><string>Fixture</string><key>CFBundleIdentifier</key><string>dev.fixture.checkout</string><key>CFBundleName</key><string>Fixture</string><key>CFBundlePackageType</key><string>APPL</string><key>NSHighResolutionCapable</key><true/></dict></plist>
P
"$T/ev" preflight | tee -a "$OUT/env.txt"
cat > "$T/home/userdata/client-settings.json" <<J
{"settings":{"onboardingCompletedAt":"2026-01-01T00:00:00.000Z","snapShotEnabled":true,"snapShotIncludeAccessibility":false,"snapShotShortcut":{"key":"k","metaKey":false,"ctrlKey":true,"shiftKey":false,"altKey":true,"modKey":false}}}
J
export T3CODE_DESKTOP_REMOTE_DEBUGGING_PORT=9333 T3CODE_DESKTOP_EXTRA_ELECTRON_ARGS=--use-mock-keychain
node scripts/dev-runner.ts dev:desktop --home-dir "$T/home" --no-seed --auto-bootstrap-project-from-cwd > "$OUT/dev.log" 2>&1 &
DEV=$!
export EV="$T/ev" FIXTURE="$T/Fixture.app" STATE="$T/home/userdata" OUT
cp e2e/drive.mjs apps/desktop/drive.tmp.mjs; node apps/desktop/drive.tmp.mjs 2>&1 | tee "$OUT/drive.log"; RC=${PIPESTATUS[0]}
screencapture -x "$OUT/final-screen.png"; cp "$STATE/client-settings.json" "$OUT/client-settings-after.json"
kill -INT $DEV; tail -40 "$OUT/dev.log"; exit $RC
