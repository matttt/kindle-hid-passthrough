# -*- mode: python ; coding: utf-8 -*-
# PyInstaller spec file for kindle-hid-passthrough

a = Analysis(
    ['kindle_hid_passthrough/main.py'],
    pathex=[],
    binaries=[],
    datas=[('kindle_hid_passthrough/config.ini', 'kindle_hid_passthrough')],
    hiddenimports=['bumble', 'aiofiles'],
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],
    excludes=[],
    noarchive=False,
)
pyz = PYZ(a.pure)
exe = EXE(
    pyz,
    a.scripts,
    a.binaries,
    a.datas,
    [],
    name='kindle-hid-passthrough',
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,  # Don't strip - causes "missing section headers" on older glibc
    upx=False,  # UPX may not work well on ARM
    upx_exclude=[],
    runtime_tmpdir=None,
    console=True,
    disable_windowed_traceback=False,
    argv_emulation=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
)
