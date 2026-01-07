# Build Plan: Static Python + Bundled Code

## Goal
Create a self-contained executable by bundling a statically-compiled Python interpreter with our application code as a zipapp. No C compilation of Python code = no branch range issues.

## Background
Instead of compiling Python to C (Nuitka) or bundling a dynamic Python (PyInstaller), we:
1. Use a pre-built static Python for ARM, OR build one ourselves
2. Bundle our code as a Python zipapp (.pyz)
3. Create a launcher that runs the zipapp with the static Python

## Approach Options

### Option E1: python-build-standalone
Use pre-built static Python from https://github.com/indygreg/python-build-standalone

```bash
# Download ARM static Python
wget https://github.com/indygreg/python-build-standalone/releases/download/20240107/cpython-3.10.13+20240107-armv7-unknown-linux-gnueabihf-install_only.tar.gz
```

### Option E2: Build static Python with musl
Use Alpine Linux (musl-based) for truly static binaries:

```dockerfile
FROM arm32v7/alpine:3.18

RUN apk add --no-cache python3 python3-dev py3-pip musl-dev gcc

# Python on Alpine is already linked against musl
```

### Option E3: Shiv/Pex zipapp
Create a self-contained zipapp with dependencies:

```bash
pip install shiv
shiv -o kindle-hid-passthrough.pyz -e kindle_hid_passthrough.main:main bumble aiofiles .
```

## Implementation Steps

### 1. Create Dockerfile using Alpine (musl-based, smaller)

```dockerfile
# Dockerfile for static Python + zipapp approach
FROM arm32v7/python:3.10-alpine

# Install build tools
RUN apk add --no-cache gcc musl-dev libffi-dev

# Install dependencies
RUN pip install --no-cache-dir \
    shiv \
    bumble>=0.0.193 \
    aiofiles>=23.0.0

WORKDIR /build

# Copy source
COPY kindle_hid_passthrough/ /build/kindle_hid_passthrough/
COPY setup.py pyproject.toml /build/

# Create zipapp with shiv
RUN shiv \
    --output-file /build/kindle-hid-passthrough.pyz \
    --entry-point kindle_hid_passthrough.main:main \
    --compile-pyc \
    --compressed \
    bumble aiofiles .

# Make it executable with bundled Python
RUN echo '#!/usr/bin/env python3' | cat - /build/kindle-hid-passthrough.pyz > /build/kindle-hid-passthrough && \
    chmod +x /build/kindle-hid-passthrough
```

### 2. Alternative: Use python-build-standalone

```dockerfile
FROM arm32v7/debian:bullseye-slim

# Download pre-built static Python
RUN apt-get update && apt-get install -y wget && \
    wget -q https://github.com/indygreg/python-build-standalone/releases/download/20240107/cpython-3.10.13+20240107-armv7-unknown-linux-gnueabihf-install_only.tar.gz && \
    tar -xzf cpython-*.tar.gz -C /opt && \
    rm cpython-*.tar.gz

ENV PATH="/opt/python/bin:$PATH"

# Install deps and create zipapp
RUN pip install shiv bumble aiofiles
# ... rest of build
```

### 3. Update build-arm.yml
- Use `ubuntu-24.04-arm` runner
- Add `--platform linux/arm/v7` to docker build
- Extract the .pyz or bundled executable

## Trade-offs

| Aspect | Static Python | PyInstaller | Nuitka |
|--------|--------------|-------------|--------|
| Binary size | Small (~10-15MB) | Medium (~30MB) | Medium (~25MB) |
| Build complexity | Low | Low | High |
| Startup time | Fast | Slower | Fastest |
| ARM compatibility | Excellent | Good | Poor |
| Dependencies | Python on target OR bundled | Bundled | Bundled |

## Variants to Test

1. **Alpine + shiv**: Smallest, requires Python on target
2. **Alpine + bundled Python**: Self-contained, uses musl
3. **python-build-standalone**: Pre-built, glibc-based

## Commands to Execute
```bash
cd /home/lzampier/Clone/kindle-hid-static-python
# Create Dockerfile.arm and update build-arm.yml
git add -A && git commit -s -m "Use static Python + zipapp approach"
git push -u origin build/static-python
gh pr create --title "Build: Static Python + zipapp" --body "..."
```

## Notes
- Kindle's glibc version may matter - check with `ssh kindle "ldd --version"`
- musl binaries are more portable but may have compatibility issues
- zipapp approach is simplest if Python exists on Kindle
