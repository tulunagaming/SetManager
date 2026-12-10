# -*- mode: python ; coding: utf-8 -*-
# pystray._win32 ausdrücklich: pystray lädt sein Windows-Teil erst zur Laufzeit.
# excludes: von der App nicht importiert, PyInstaller nahm sie nur mit, weil sie installiert sind (CEO 09.12.2026, LIZENZEN.md).
# Bauvorlage wie Taint-Finder (D:\Projekte\Taint-Finder\Taint-Finder.spec): eine tragbare .exe ohne Konsole.
a = Analysis(['start_setmanager.py'], pathex=['.'], binaries=[], datas=[('setmanager_app/setmanager.ico', 'setmanager_app')],
             hiddenimports=['pystray._win32'], hookspath=[], hooksconfig={}, runtime_hooks=[],
             excludes=['numpy', 'yaml', 'charset_normalizer', 'psutil'], noarchive=False, optimize=0)
pyz = PYZ(a.pure)
exe = EXE(pyz, a.scripts, a.binaries, a.datas, [], name='SetManager', debug=False, bootloader_ignore_signals=False,
          strip=False, upx=True, upx_exclude=[], runtime_tmpdir=None, console=False, disable_windowed_traceback=False,
          argv_emulation=False, target_arch=None, codesign_identity=None, entitlements_file=None,
          icon='setmanager_app/setmanager.ico')
