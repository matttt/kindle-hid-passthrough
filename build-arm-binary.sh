#!/bin/bash
# Build ARM hard-float zipapp for Kindle HID Passthrough using Docker + QEMU
# This creates a Python zipapp that can run on the Kindle (requires Python on target)

set -e  # Exit on error

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "Building ARM zipapp for Kindle HID Passthrough..."
echo "Using static Python + shiv zipapp approach"
echo ""

# Build the Docker image and create zipapp
docker build \
    --network=host \
    --platform linux/arm/v7 \
    -f Dockerfile.arm \
    -t kindle-hid-passthrough-builder \
    .

echo ""
echo "Build complete! Extracting artifacts..."
echo ""

# Create output directory
mkdir -p dist

# Extract the artifacts from the container
CONTAINER_ID=$(docker create kindle-hid-passthrough-builder)
docker cp "$CONTAINER_ID:/build/dist/." ./dist/
docker rm "$CONTAINER_ID"

echo "=== Zipapp ==="
file ./dist/kindle-hid-passthrough.pyz
ls -lh ./dist/kindle-hid-passthrough.pyz

echo ""
echo "=== Launcher script ==="
cat ./dist/kindle-hid-passthrough

echo ""
echo "=== Total size ==="
du -sh ./dist/

echo ""
echo "To deploy to Kindle:"
echo "  scp ./dist/kindle-hid-passthrough.pyz kindle:/mnt/us/kindle_hid_passthrough/"
echo "  scp ./dist/kindle-hid-passthrough kindle:/mnt/us/kindle_hid_passthrough/"
echo ""
echo "Then run on Kindle:"
echo "  python3 /mnt/us/kindle_hid_passthrough/kindle-hid-passthrough.pyz"
echo "  # or use the launcher script:"
echo "  /mnt/us/kindle_hid_passthrough/kindle-hid-passthrough"
