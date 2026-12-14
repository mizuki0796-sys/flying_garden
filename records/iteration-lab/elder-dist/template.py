import io, zipfile, urllib.request, pathlib, shutil, time
from urllib.error import HTTPError
base="https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz"
def read_range(start,end):
    for i in range(4):
        try:
            req=urllib.request.Request(base,headers={"Range":f"bytes={start}-{end}","User-Agent":"Godot-export-template"})
            with urllib.request.urlopen(req,timeout=90) as r:
                if r.status!=206 or not r.headers.get("Content-Range","").startswith(f"bytes {start}-"): raise ValueError(str(r.headers.get("Content-Range")))
                b=r.read()
                if len(b)!=end-start+1: raise ValueError(len(b))
                return b
        except Exception as e:
            if i==3:raise
            time.sleep(1)
class Remote(io.RawIOBase):
    pos=0
    size=1281349702
    def seek(self,offset,whence=0):
        self.pos=offset+(self.pos if whence==1 else self.size if whence==2 else 0)
        return self.pos
    def tell(self):return self.pos
    def read(self,n=-1):
        end=min(self.size,self.pos+n) if n>=0 else self.size
        if end<=self.pos:return b""
        data=read_range(self.pos,end-1)
        self.pos=end
        return data
with zipfile.ZipFile(Remote()) as z:
    name=next(n for n in z.namelist() if n.endswith('/windows_release_x86_64.exe'))
    # ZipExtFile checks CRC when the complete entry is read.
    pathlib.Path(__file__).with_name('windows-template.exe').write_bytes(z.read(name))
    print(name,flush=True)
