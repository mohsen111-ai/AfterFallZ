"""Verify the CC0 input data against Git's blob IDs, offline."""
import json,hashlib
from pathlib import Path
src=Path(__file__).resolve().parent
assets=json.loads((src/'assets.json').read_text())
blobs=json.loads((src/'git-blobs.json').read_text())
for file,path in assets.items():
 data=(src/file).read_bytes()
 blob=hashlib.sha1(b'blob '+str(len(data)).encode()+b'\0'+data).hexdigest()
 if blob!=blobs[path]:raise ValueError(file)
print(len(assets),'CC0 input files verified')
