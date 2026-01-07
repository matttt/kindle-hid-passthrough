#!/bin/sh
# Kindle HID Passthrough - Self-extracting launcher
# Extracts to persistent location and runs from there

INSTALL_DIR="/mnt/us/hid-passthrough"
PYTHON="${KINDLE_PYTHON:-/mnt/us/python3.10-kindle/bin/python3.10}"

# Get the directory where this script is running (temp extraction dir)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# If we're in a temp dir, copy to persistent location
if echo "$SCRIPT_DIR" | grep -q "^/tmp\|^/var/tmp"; then
    echo "Installing to $INSTALL_DIR..."
    mkdir -p "$INSTALL_DIR"
    cp -r "$SCRIPT_DIR"/* "$INSTALL_DIR/"
    chmod +x "$INSTALL_DIR/run.sh"
    # Run from installed location
    SCRIPT_DIR="$INSTALL_DIR"
fi

# Remove system cryptography to force bumble's builtin crypto
if [ -d "/mnt/us/python3.10-kindle/lib/python3.10/site-packages/cryptography" ]; then
    rm -rf /mnt/us/python3.10-kindle/lib/python3.10/site-packages/cryptography 2>/dev/null || true
fi

# Add our lib directory to Python path
export PYTHONPATH="${SCRIPT_DIR}/lib:${PYTHONPATH}"

# Run the main module
exec "$PYTHON" -m kindle_hid_passthrough.main "$@"
