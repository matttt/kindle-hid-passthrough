# Build Plan: Use PyInstaller Instead of Nuitka

## Goal
Replace Nuitka with PyInstaller to avoid the ARM "conditional branch out of range" error entirely. PyInstaller bundles Python interpreter + bytecode without compiling to C.

## Background
Nuitka compiles Python to C, which then gets compiled by GCC. Large modules like `bumble.hci` generate massive C code that exceeds ARM's branch range limits. PyInstaller takes a different approach - it bundles the Python interpreter with bytecode, avoiding C compilation entirely.

## Implementation Steps

### 1. Create new Dockerfile.arm for PyInstaller

```dockerfile
# Dockerfile for building Kindle HID Passthrough ARM binary
# Uses PyInstaller instead of Nuitka
FROM arm32v7/python:3.10-slim-bullseye

# Install build dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    binutils \
    && rm -rf /var/lib/apt/lists/*

# Install PyInstaller and dependencies
RUN pip install --no-cache-dir \
    pyinstaller \
    bumble>=0.0.193 \
    aiofiles>=23.0.0

WORKDIR /build

# Copy source files
COPY kindle_hid_passthrough/*.py /build/kindle_hid_passthrough/
COPY kindle_hid_passthrough/config.ini /build/kindle_hid_passthrough/

# Build with PyInstaller
# --onefile: single executable
# --strip: strip symbols to reduce size
RUN pyinstaller \
    --onefile \
    --strip \
    --name kindle-hid-passthrough \
    --add-data "kindle_hid_passthrough/config.ini:kindle_hid_passthrough" \
    --hidden-import=bumble \
    --hidden-import=aiofiles \
    kindle_hid_passthrough/main.py

# Output will be at /build/dist/kindle-hid-passthrough
```

### 2. Update build-arm.yml
- Use native ARM64 runner: `runs-on: ubuntu-24.04-arm`
- Remove QEMU setup steps
- Add `--platform linux/arm/v7` to docker build
- Update binary extraction path to `/build/dist/kindle-hid-passthrough`

### 3. Create PyInstaller spec file (optional)
If more control needed, create `kindle-hid-passthrough.spec`:

```python
# kindle-hid-passthrough.spec
a = Analysis(
    ['kindle_hid_passthrough/main.py'],
    pathex=[],
    binaries=[],
    datas=[('kindle_hid_passthrough/config.ini', 'kindle_hid_passthrough')],
    hiddenimports=['bumble', 'aiofiles'],
    hookspath=[],
    noarchive=False,
)
pyz = PYZ(a.pure)
exe = EXE(
    pyz,
    a.scripts,
    a.binaries,
    a.datas,
    name='kindle-hid-passthrough',
    strip=True,
    upx=False,  # UPX may not work well on ARM
)
```

### 4. Test
- Push branch and create PR
- Verify CI builds successfully
- Download artifact and test on Kindle

## Expected Outcome
- No C compilation = no branch range errors
- Faster build times (no GCC compilation of Python code)
- Larger binary (includes Python interpreter, ~15-30MB)
- Reliable builds

## Trade-offs
| Aspect | Nuitka | PyInstaller |
|--------|--------|-------------|
| Binary size | Smaller (~25MB) | Larger (~30-40MB) |
| Build complexity | High (C compilation) | Low (bundling) |
| ARM compatibility | Problematic | Good |
| Startup time | Faster | Slightly slower |

## Commands to Execute
```bash
cd /home/lzampier/Clone/kindle-hid-pyinstaller
# Rewrite Dockerfile.arm and update build-arm.yml as described above
git add -A && git commit -s -m "Switch from Nuitka to PyInstaller"
git push -u origin build/pyinstaller
gh pr create --title "Build: Switch to PyInstaller" --body "..."
```
