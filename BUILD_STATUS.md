# Build Status: Complete

## Summary

Successfully implemented ARM binary build for Kindle using Nuitka with a syscall compatibility wrapper.

## Problem

The original Nuitka build failed with "conditional branch out of range" assembler errors on ARM due to large C code generated from `bumble.hci` module.

Switching to PyInstaller or different Python versions revealed a deeper issue: Kindle's kernel 4.9.77 is missing `pwritev2`/`preadv2` syscalls that any Python 3.8+ binary requires.

## Solution

1. **Nuitka with module exclusion**: Exclude `bumble.hci` from C compilation using `--nofollow-import-to=bumble.hci` to avoid branch range errors

2. **Syscall wrapper library**: Build a small shared library that intercepts `pwritev2`/`preadv2` calls and falls back to older `pwritev`/`preadv` syscalls

3. **Alpine/musl base**: Use Alpine Linux with musl libc for better portability than glibc

## Build Artifacts

| File | Size | Description |
|------|------|-------------|
| `kindle-hid-passthrough` | 18MB | Main Nuitka-compiled binary |
| `libsyscall_wrapper.so` | 5KB | Syscall compatibility shim |
| `run.sh` | 260B | Wrapper script with LD_PRELOAD |

## Usage

Copy all three files to the same directory on Kindle, then:

```bash
./run.sh --help
./run.sh --daemon
```

Or manually:

```bash
export TMPDIR=/mnt/us/kindle_hid_passthrough
export LD_PRELOAD=/mnt/us/kindle_hid_passthrough/libsyscall_wrapper.so
./kindle-hid-passthrough --daemon
```

## Technical Details

### Why 3 files instead of 1?

The syscall wrapper must be loaded via `LD_PRELOAD` before the Python interpreter initializes. This requires it to exist as a separate file before the main binary starts.

### Syscall Wrapper

```c
ssize_t preadv2(int fd, const struct iovec *iov, int iovcnt, off_t offset, int flags) {
    return preadv(fd, iov, iovcnt, offset);
}

ssize_t pwritev2(int fd, const struct iovec *iov, int iovcnt, off_t offset, int flags) {
    return pwritev(fd, iov, iovcnt, offset);
}
```

The wrapper ignores the `flags` parameter (used for RWF_NOWAIT, RWF_HIPRI, etc.) and falls back to the older syscalls. This is safe for Python's use case.

### Build Configuration

- **Base image**: `arm32v7/python:3.11-alpine`
- **Compiler flags**: `-mword-relocations -mlong-calls -ffunction-sections -fdata-sections`
- **Nuitka mode**: `--mode=onefile`
- **Excluded modules**: `bumble.hci`, `pytest`, `unittest`, `setuptools`

## CI/CD

GitHub Actions workflow at `.github/workflows/build-arm.yml`:
- Runs on `ubuntu-24.04-arm` (native ARM64 runner)
- Builds ARMv7 binary using Docker with `--platform linux/arm/v7`
- Uploads artifacts: binary + wrapper + script
- Creates GitHub releases on tags

## Tested On

- Kindle Paperwhite with kernel 4.9.77-lab126
- Binary successfully executes `--help` and starts daemon mode

## PR

https://github.com/zampierilucas/kindle-hid-passthrough/pull/2
