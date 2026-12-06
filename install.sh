#!/bin/zsh
set -euo pipefail

REPO="xnpty/LOQ-Vantage"
APP_NAME="LOQ Vantage.app"
DEST="/Applications/$APP_NAME"
KEXT_NAME="LOQVantageSMC.kext"
WITH_KEXT=0
UNINSTALL=0

for arg in "$@"; do
    case "$arg" in
        --with-kext|--full) WITH_KEXT=1 ;;
        --uninstall) UNINSTALL=1 ;;
        -h|--help)
            echo "Usage:"
            echo "  Install app only       : curl -fsSL https://raw.githubusercontent.com/$REPO/main/install.sh | zsh"
            echo "  Install app + kext EFI : curl -fsSL https://raw.githubusercontent.com/$REPO/main/install.sh | zsh -s -- --with-kext"
            echo "  Uninstall app          : curl -fsSL https://raw.githubusercontent.com/$REPO/main/install.sh | zsh -s -- --uninstall"
            exit 0
            ;;
    esac
done

if [[ "$UNINSTALL" -eq 1 ]]; then
    echo "==> Removing $APP_NAME..."
    killall LOQVantage 2>/dev/null || true
    if [[ -w "/Applications" || ! -e "$DEST" ]]; then
        rm -rf "$DEST"
    else
        sudo rm -rf "$DEST"
    fi
    echo "✓ Uninstalled $APP_NAME"
    echo "Note: EFI/OC/Kexts/$KEXT_NAME (if installed) was left untouched for boot safety."
    exit 0
fi

TMP_DIR="$(mktemp -d)"
MOUNTED_EFI_DEV=""
cleanup() {
    if [[ -n "$MOUNTED_EFI_DEV" ]]; then
        diskutil unmount "$MOUNTED_EFI_DEV" >/dev/null 2>&1 || sudo diskutil unmount "$MOUNTED_EFI_DEV" >/dev/null 2>&1 || true
    fi
    rm -rf "$TMP_DIR"
}
trap cleanup EXIT

echo "==> Querying latest release from github.com/$REPO..."
RELEASE_JSON="$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" 2>/dev/null || true)"

APP_ZIP_URL="$(
    printf '%s' "$RELEASE_JSON" \
        | grep -Eo 'https://github\.com/[^"]+/releases/download/[^"]+/LOQ-Vantage-[^"]+-macOS\.zip' \
        | head -n 1 || true
)"
if [[ -z "$APP_ZIP_URL" ]]; then
    APP_ZIP_URL="https://github.com/$REPO/releases/latest/download/LOQ-Vantage-v1.0.0-macOS.zip"
fi

echo "==> Downloading $(basename "$APP_ZIP_URL")..."
curl -fL --progress-bar "$APP_ZIP_URL" -o "$TMP_DIR/LOQ-Vantage.zip"

echo "==> Extracting $APP_NAME..."
ditto -x -k "$TMP_DIR/LOQ-Vantage.zip" "$TMP_DIR/extract-app"

APP_SRC="$(find "$TMP_DIR/extract-app" -maxdepth 2 -name "$APP_NAME" -type d | head -n 1)"
if [[ -z "$APP_SRC" ]]; then
    echo "Error: $APP_NAME not found in downloaded archive." >&2
    exit 1
fi

echo "==> Installing $APP_NAME to $DEST..."
killall LOQVantage 2>/dev/null || true
if [[ -w "/Applications" ]]; then
    rm -rf "$DEST"
    cp -R "$APP_SRC" "$DEST"
    xattr -cr "$DEST" 2>/dev/null || true
else
    sudo rm -rf "$DEST"
    sudo cp -R "$APP_SRC" "$DEST"
    sudo xattr -cr "$DEST" 2>/dev/null || true
fi
touch "$DEST" 2>/dev/null || true
echo "✓ Installed $DEST"

# Optional: Full install with LOQVantageSMC.kext + -reycpupower into OpenCore EFI
if [[ "$WITH_KEXT" -eq 1 ]]; then
    echo ""
    echo "==> [Full Install] Installing $KEXT_NAME + -reycpupower into OpenCore EFI..."

    KEXT_ZIP_URL="$(
        printf '%s' "$RELEASE_JSON" \
            | grep -Eo 'https://github\.com/[^"]+/releases/download/[^"]+/LOQVantageSMC-[^"]+\.kext\.zip' \
            | head -n 1 || true
    )"
    if [[ -z "$KEXT_ZIP_URL" ]]; then
        KEXT_ZIP_URL="https://github.com/$REPO/releases/latest/download/LOQVantageSMC-v2.2.1-loq.kext.zip"
    fi

    echo "==> Downloading $(basename "$KEXT_ZIP_URL")..."
    curl -fL --progress-bar "$KEXT_ZIP_URL" -o "$TMP_DIR/LOQVantageSMC.kext.zip"
    ditto -x -k "$TMP_DIR/LOQVantageSMC.kext.zip" "$TMP_DIR/extract-kext"

    KEXT_SRC="$(find "$TMP_DIR/extract-kext" -maxdepth 2 -name "$KEXT_NAME" -type d | head -n 1)"
    if [[ -z "$KEXT_SRC" ]]; then
        echo "Error: $KEXT_NAME not found in downloaded archive." >&2
        exit 1
    fi

    # 1. Locate mounted OpenCore EFI or mount boot disk EFI automatically
    EFI_OC=""
    if [[ -f "/Volumes/EFI/EFI/OC/config.plist" ]]; then
        EFI_OC="/Volumes/EFI/EFI/OC"
    else
        for vol in /Volumes/*; do
            if [[ -f "$vol/EFI/OC/config.plist" ]]; then
                EFI_OC="$vol/EFI/OC"
                break
            fi
        done
    fi

    if [[ -z "$EFI_OC" ]]; then
        ROOT_DISK="$(diskutil info / | awk -F': *' '/Part of Whole/{print $2; exit}')"
        EFI_DEV="$(diskutil list "$ROOT_DISK" | awk '/EFI/{print $NF; exit}')"
        if [[ -z "$EFI_DEV" ]]; then
            echo "Error: Could not find EFI partition automatically. Please mount your OpenCore EFI and re-run." >&2
            exit 1
        fi
        echo "==> Mounting EFI partition (/dev/$EFI_DEV)..."
        if diskutil mount "$EFI_DEV" >/dev/null 2>&1 || sudo diskutil mount "$EFI_DEV" >/dev/null 2>&1; then
            MOUNTED_EFI_DEV="$EFI_DEV"
            EFI_MP="$(diskutil info "$EFI_DEV" | awk -F': *' '/Mount Point/{print $2; exit}')"
            if [[ -f "$EFI_MP/EFI/OC/config.plist" ]]; then
                EFI_OC="$EFI_MP/EFI/OC"
            fi
        fi
    fi

    if [[ -z "$EFI_OC" || ! -f "$EFI_OC/config.plist" ]]; then
        echo "Error: OpenCore EFI/OC/config.plist not found. App was installed; install $KEXT_NAME manually." >&2
        exit 1
    fi

    echo "==> Found OpenCore EFI at: $EFI_OC"
    TS="$(date +%Y%m%d-%H%M%S)"
    CFG="$EFI_OC/config.plist"
    BAK="$EFI_OC/config.plist.bak-loqvantage-$TS"
    KEXT_DST="$EFI_OC/Kexts/$KEXT_NAME"

    # Helper runner (uses sudo only when EFI is not user-writable)
    SUDO_CMD=""
    if [[ ! -w "$EFI_OC" ]]; then
        SUDO_CMD="sudo"
    fi

    echo "==> Backing up config.plist -> $(basename "$BAK")"
    $SUDO_CMD cp -p "$CFG" "$BAK"

    echo "==> Copying $KEXT_NAME -> $KEXT_DST"
    $SUDO_CMD rm -rf "$KEXT_DST"
    $SUDO_CMD cp -R "$KEXT_SRC" "$KEXT_DST"

    echo "==> Updating config.plist (Kernel->Add + boot-args -reycpupower)..."
    TMP_CFG="$TMP_DIR/config.plist.new"
    python3 - "$CFG" "$TMP_CFG" <<'PYEOF'
import sys, plistlib

cfg_in, cfg_out = sys.argv[1], sys.argv[2]
with open(cfg_in, "rb") as f:
    pl = plistlib.load(f)

kadd = pl.get("Kernel", {}).get("Add", [])
kadd = [k for k in kadd if k.get("BundlePath") != "LOQVantageSMC.kext"]

new_entry = {
    "Arch": "Any",
    "BundlePath": "LOQVantageSMC.kext",
    "Comment": "LOQVantageSMC v2.2.1 (SmartFanMode 0xFF Custom patch)",
    "Enabled": True,
    "ExecutablePath": "Contents/MacOS/LOQVantageSMC",
    "MaxKernel": "",
    "MinKernel": "",
    "PlistPath": "Contents/Info.plist",
}

new_kadd = []
inserted = False
for k in kadd:
    bp = k.get("BundlePath", "")
    if bp in ("ReYogaSMC.kext", "YogaSMC.kext"):
        k["Enabled"] = False
        new_kadd.append(k)
        if not inserted:
            new_kadd.append(new_entry)
            inserted = True
    else:
        new_kadd.append(k)

if not inserted:
    # Insert right after VirtualSMC.kext (or at end if not found)
    idx = next((i + 1 for i, k in enumerate(new_kadd) if k.get("BundlePath") == "VirtualSMC.kext"), len(new_kadd))
    new_kadd.insert(idx, new_entry)

pl["Kernel"]["Add"] = new_kadd

nvram_add = pl.setdefault("NVRAM", {}).setdefault("Add", {})
apple_guid = nvram_add.setdefault("7C436110-AB2A-4BBB-A880-FE41995C9F82", {})
ba = apple_guid.get("boot-args", "")
tokens = ba.split()
if "-reycpupower" not in tokens:
    tokens.append("-reycpupower")
apple_guid["boot-args"] = " ".join(tokens)

with open(cfg_out, "wb") as f:
    plistlib.dump(pl, f, sort_keys=False)
PYEOF

    # Strict validation before replacing live config.plist
    plutil -lint "$TMP_CFG"
    $SUDO_CMD cp "$TMP_CFG" "$CFG"
    echo "✓ Installed $KEXT_NAME and updated $CFG (backup: $BAK)"
    echo "⚠ Reboot macOS to load $KEXT_NAME (unlocks direct EC 255 purple-LED Custom Mode)."
fi

echo "==> Launching LOQ Vantage..."
open "$DEST"
