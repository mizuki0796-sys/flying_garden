import concurrent.futures, urllib.request, os, pathlib, time, hashlib
folder=pathlib.Path(__file__).parent
url='https://modelscope.cn/models/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/master/qwen2.5-1.5b-instruct-q4_k_m.gguf'
total=1117320736
piece=16*1024*1024
start=384*1024*1024
def get(seg):
    a,b=seg
    p=folder/f'model-{a}.part'
    if p.exists() and p.stat().st_size==b-a+1:return p
    for retry in range(4):
        try:
            req=urllib.request.Request(url+f'?range_start={a}&v={retry}',headers={'Range':f'bytes={a}-{b}','User-Agent':'model-packager'})
            with urllib.request.urlopen(req,timeout=65) as r:
                if r.status!=206 or not r.headers.get('Content-Range','').startswith(f'bytes {a}-{b}/'): raise ValueError(f'unsupported range: {r.status}, {r.headers.get("Content-Range")}')
                data=r.read()
                if len(data)!=b-a+1:raise ValueError('partial')
                p.write_bytes(data)
                print('received',a,flush=True)
                return p
        except Exception as err:
            if retry==3 or isinstance(err,ValueError):raise
            time.sleep(1+retry)
chunks=[(a,min(a+piece,total)-1) for a in range(start,total,piece)]
with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool: parts=list(pool.map(get,chunks))
src=folder/'model.download'
if (folder/'grandpa.gguf').exists():exit()
if src.stat().st_size<start:raise RuntimeError('initial segment not ready')
h=hashlib.sha256()
with (folder/'verified.tmp').open('wb') as out:
    left=start
    with src.open('rb') as f:
        while left:
            data=f.read(min(8*1024*1024,left))
            if not data:raise EOFError
            out.write(data);h.update(data);left-=len(data)
    for part in parts:
        data=part.read_bytes();out.write(data);h.update(data)
if h.hexdigest()!='6a1a2eb6d15622bf3c96857206351ba97e1af16c30d7a74ee38970e434e9407e':raise ValueError('SHA mismatch')
os.replace(folder/'verified.tmp',folder/'grandpa.gguf')
print('model verified',flush=True)
