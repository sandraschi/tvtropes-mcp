# -*- mode: python ; coding: utf-8 -*-
from PyInstaller.utils.hooks import collect_data_files, collect_submodules, copy_metadata

datas = [('src/tvtropes_mcp', 'tvtropes_mcp'), ('scraper', 'scraper')]
for _pkg in ('fastmcp', 'mcp', 'prefab-ui', 'email-validator'):
    datas += copy_metadata(_pkg)
datas += collect_data_files('prefab_ui') + collect_data_files('curl_cffi')

a = Analysis(
    ['run_server.py'], pathex=['src'],
    datas=datas,
    hiddenimports=[
        'uvicorn.logging', 'uvicorn.loops', 'uvicorn.loops.asyncio',
        'uvicorn.protocols', 'uvicorn.protocols.http',
        'uvicorn.protocols.http.httptools_impl', 'uvicorn.protocols.http.h11_impl',
        'uvicorn.lifespan', 'uvicorn.lifespan.on',
        'starlette.middleware.cors',
        '_strptime', '_datetime', 'mcp.types', 'cachetools', 'joserfc', 'joserfc.jwk', 'joserfc.jwt',
        'lancedb', 'pyarrow', 'lxml', 'yaml', 'curl_cffi',
        *collect_submodules('key_value'), *collect_submodules('tvtropes_mcp'), *collect_submodules('scraper'),
    ],
    excludes=['tkinter', 'setuptools', 'pip', 'wheel', 'test', 'tests', 'unittest', '_distutils_hack'],
    noarchive=True,
)
# Top-level packages only. Matching anywhere in the path also removed numpy's OpenBLAS
# ('scipy' is part of its file name), and pyarrow is needed by lancedb.
SKIP = {'torch', 'playwright', 'bitsandbytes', 'llvmlite', 'pymupdf', 'grpc', 'numba', 'cython', 'google',
        'azure', 'boto3', 'botocore', 'matplotlib', 'pil', 'pandas', 'scipy', 'sklearn', 'onnxruntime'}
a.binaries = [b for b in a.binaries if b[0].replace('\\', '/').split('/')[0].lower() not in SKIP]
pyz = PYZ(a.pure)
exe = EXE(pyz, a.scripts, a.binaries, a.zipfiles, a.datas,
          name='tvtropes-mcp-backend', debug=False, strip=False, upx=False,
          upx_exclude=[], runtime_tmpdir=None, console=True)  # native shell starts it with CREATE_NO_WINDOW; stdio needs real handles
