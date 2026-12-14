import ctypes as c,time,subprocess,os,zipfile
from ctypes import wintypes as w
from pathlib import Path
from PIL import ImageGrab
u=c.windll.user32
u.SetProcessDPIAware()
root=Path.cwd(); cache=root/'.codex_tmp/elder-dist'; out=cache/'player-unpacked'; out.mkdir(exist_ok=True)
with zipfile.ZipFile(root/'artifacts/FlyingGarden-Windows-x64-offline.zip') as z:z.extractall(out)
temp=cache/'qa-profile';temp.mkdir(exist_ok=True)
p=subprocess.Popen([str(out/'FlyingGarden.exe'),'--resolution','1152x648','--audio-driver','Dummy','--log-file',str(cache/'ui-player.log')],cwd=out,env={**os.environ,'APPDATA':str(temp)})
hw=[]
@c.WINFUNCTYPE(w.BOOL,w.HWND,w.LPARAM)
def find(h,l):
 pid=w.DWORD();u.GetWindowThreadProcessId(h,c.byref(pid))
 if pid.value==p.pid and u.IsWindowVisible(h):
  r=w.RECT();u.GetClientRect(h,c.byref(r))
  if r.right>=1000:hw.append(h)
 return True
try:
 for i in range(100):
  u.EnumWindows(find,0)
  if hw:break
  time.sleep(.1)
 h=hw[0];time.sleep(1.8)
 def click(x,y):
  lp=x+(y<<16)
  for msg,button in [(512,0),(513,1),(514,0)]:
   u.PostMessageW(h,msg,button,lp);time.sleep(.08)
 click(567,360);time.sleep(1.0);click(930,615);time.sleep(1);click(510,595)
 def shot(n):
  pt=w.POINT(0,0);u.ClientToScreen(h,c.byref(pt))
  ImageGrab.grab((pt.x,pt.y,pt.x+1152,pt.y+648),all_screens=True).save(cache/n)
 for ch in '爷爷，晚风舒服吗？':
  u.PostMessageW(h,258,ord(ch),1);time.sleep(.08)
 shot('player-question.png');click(820,596)
 found=False
 for i in range(140):
  if list(temp.rglob('elder-*.txt')):found=True
  elif found:break
  time.sleep(.1)
 time.sleep(.5);shot('player-reply.png')
 print('Live packaged model prompt observed:',found,flush=True)
 if not found:raise ValueError('Submission not verified')
finally:p.terminate();p.wait()
