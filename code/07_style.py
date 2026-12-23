"""Redraw the original charts in a temporary directory without touching the frozen outputs."""
from pathlib import Path
import shutil, subprocess, tempfile
root=Path(__file__).resolve().parents[1]
out=root/'figures'/'print'
out.mkdir(exist_ok=True)
colors=dict(zip('00796D 114E59 16393E 328F88 48676C 7CC7B7 8CA8A7 9A3E1B BC571A C2E6DD C7E9E2 DBE6E4 DDE6E6 DEE8E8 DFE9E8 EBF0F0 EDF6F4'.split(),
                '274E78 183352 202733 436789 535D6A 829FBD 98A6B5 8D311F A43C22 D6E0EC D6E0EC DDDDDD DDDDDD E5E5E5 E6E6E6 EEEEEE F4F5F6'.split()))
with tempfile.TemporaryDirectory() as temp:
 t=Path(temp)
 for folder in ['code','data','results']:shutil.copytree(root/folder,t/folder)
 (t/'figures').mkdir()
 for file in ['02_plots.R','03_charts_utf8.R','04_charts_utf8.R']:
  p=t/'code'/file
  s=p.read_text(encoding='utf-8-sig')
  for a,b in colors.items():s=s.replace('#'+a,'#'+b)
  p.write_text(s,encoding='utf8')
 for script in ['02_eda','03_charts','04_charts']:
  subprocess.run(['Rscript','code/'+script+'.R'],cwd=t,check=True)
 for img in (t/'figures').glob('0*.png'):shutil.copy2(img,out)
