import re,sys
import os
root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')+'/'
s=open(root+'index.html',encoding='utf-8').read()
src=''.join(re.findall(r'<style[^>]*>(.*?)</style>',s,re.S))+'\n'+open(root+'css/x3.css',encoding='utf-8').read()
src=re.sub(r'/\*.*?\*/','',src,flags=re.S)
BG={'#fff':'#000000','#ffffff':'#000000','#ffffffe0':'#000000e0','#ffffffe6':'#2c2c2ee6','#ffffffd9':'#1c1c1ed9','#ffffffc0':'#2c2c2ec0','#ffffffb0':'#2c2c2eb0','#ffffff80':'#1c1c1e80','#ffffff8c':'#ffffff1f','#fffffff0':'#000000f0','#f5f5f7':'#1c1c1e','#e8e8ed':'#2c2c2e','#ececf0':'#1c1c1e','#d2d2d7':'#38383a','#dcdce1':'#3a3a3c',
 '#1d1d1f':'#f5f5f7','#1d1d1f0f':'#ffffff1a','#1d1d1f08':'#ffffff0a','#0077ed':'#0077ed','#f3e4d8':'#3a2a1e','#fbf0d4':'#3a3018',
 '#eee':'#1c1c1e','#f1f1f1':'#1c1c1e','#f2f2f2':'#1c1c1e','#f4f4f4':'#1c1c1e','#e9e9e9':'#2c2c2e','#e5e5e5':'#2c2c2e','#e3e3e3':'#2c2c2e','#161616':'#f5f5f7'}
FG={'#1d1d1f':'#f5f5f7','#161616':'#f5f5f7','#6e6e73':'#a1a1a6','#424245':'#d1d1d6','#0066cc':'#2997ff','#d2d2d7':'#38383a','#e8e8ed':'#2c2c2e','#bf4800':'#ff9f0a','#777':'#a1a1a6','#e9e9e9':'#38383a','#e5e5e5':'#38383a','#eee':'#38383a','#8a4b1f':'#e2a676','#8a6100':'#f6dc8c','#248a3d':'#30d158'}
BGP=('background','background-color','fill','box-shadow','outline','--bg','--line')
SKIP=re.compile(r'data-theme="(bw|wb|gold)"|\.x3cine|\.bt[12]')
def conv(prop,val):
    p=prop.strip().lower();m=BG if p.startswith(BGP) else FG
    out=re.sub(r'#[0-9a-fA-F]{3,8}\b',lambda k:m.get(k.group(0).lower(),k.group(0)),val)
    return out if out!=val else None
def pref(sel):
    r=[]
    for x in sel.split(','):
        x=x.strip()
        if x.startswith(':root'): x='[data-mode="dark"]'+x[5:]
        elif x.startswith('html'): x=re.sub(r'^html','html[data-mode="dark"]',x,count=1)
        else: x='[data-mode="dark"] '+x
        r.append(x)
    return ','.join(r)
def walk(t):
    out=[];i=0;n=len(t)
    while i<n:
        j=t.find('{',i)
        if j<0:break
        head=t[i:j].strip();d=1;k=j+1
        while d and k<n:
            if t[k]=='{':d+=1
            elif t[k]=='}':d-=1
            k+=1
        body=t[j+1:k-1]
        if head.startswith('@media') or head.startswith('@supports'):
            inner=walk(body)
            if inner: out.append(head+'{'+''.join(inner)+'}')
        elif head.startswith('@'): pass
        elif not SKIP.search(head):
            ds=[];dk='#1d1d1f' in re.sub(r'color:[^;]*','',body.lower()) and 'background' in body
            for dec in body.split(';'):
                if dk and dec.split(':')[0].strip()=='color' and re.search(r'#fff\b|#ffffff\b',dec,re.I): ds.append('color:#1d1d1f'+(' !important' if '!important' in dec else '')); continue
                if ':' not in dec: continue
                pr,v=dec.split(':',1);c=conv(pr,v)
                if c is not None: ds.append(pr.strip()+':'+c.strip())
            if ds: out.append(pref(head)+'{'+';'.join(ds)+'}')
        i=k
    return out
rules=walk(src)
extra=open(root+'outils/dark_extra.css',encoding='utf-8').read()
open(root+'css/dark.css','w',encoding='utf-8').write('/* Mode sombre : généré par script à partir des couleurs du mode clair (index.html + css/x3.css), puis retouches à la fin */\n'+'\n'.join(rules)+'\n'+extra)
print(len(rules))
