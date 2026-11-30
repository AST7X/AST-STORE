import re,sys
import os
root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')+'/'
s=open(root+'index.html',encoding='utf-8').read()
src=''.join(re.findall(r'<style[^>]*>(.*?)</style>',s,re.S))+'\n'+open(root+'css/x3.css',encoding='utf-8').read()
src=re.sub(r'/\*.*?\*/','',src,flags=re.S)
BG={'#e0ddd6':'#0f0e0c','#e0ddd6e0':'#0f0e0ce0','#d3cfc5':'#1c1a16','#cdc8bd':'#2a2722','#e8e5de':'#171511','#e9e6df':'#1a1814','#f4f2ed':'#1c1a16','#c8c3b8':'#2a2722','#bfb9ad':'#3a362f',
 '#1a1a17':'#d9b24a','#fff':'#171511','#ffffff':'#171511','#fffdf8':'#171511','#fffdf6':'#171511','#f0ebdf':'#1c1a16','#efebe2':'#1c1a16','#eee':'#1c1a16','#f1f1f1':'#1c1a16','#f2f2f2':'#1c1a16','#f4f4f4':'#1c1a16','#e9e9e9':'#2a2722','#e5e5e5':'#2a2722','#e3e3e3':'#2a2722','#fff6d9':'#2a2312','#ecdfb8':'#3a2f12','#ffffffd9':'#171511d9','#ffffffc0':'#171511c0','#ffffffb0':'#1c1a16b0','#ffffff80':'#17151180'}
FG={'#1a1a17':'#ece7dc','#161616':'#ece7dc','#e0ddd6':'#14110a','#6d685e':'#a49d8e','#7a7468':'#948e80','#8a7f6f':'#948e80','#777':'#948e80','#cdc8bd':'#2a2722','#bfb9ad':'#3a362f','#a39d90':'#5a554b','#d3cfc5':'#2a2722','#8f6b0c':'#e0bd5a','#e9e9e9':'#2a2722','#e5e5e5':'#2a2722','#eee':'#2a2722','#4a463d':'#bdb6a4','#1a1a1714':'#ffffff14','#1a1a1720':'#ffffff20'}
BGP=('background','background-color','fill','box-shadow','outline','--bg','--line')
SKIP=re.compile(r'data-theme="(bw|wb|gold)"|\.x3cine|promo3|\.p3|\.club|\.clb|\.clr|#cd|\.lv\.|\.bt[12]')
def conv(prop,val):
    p=prop.strip().lower();m=BG if p.startswith(BGP) else FG
    if p in('stroke',): m=dict(FG,**{'#1a1a17':'#d9b24a'})
    if p.startswith('border') and '#1a1a17' in val.lower(): m=dict(FG)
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
            ds=[]
            for dec in body.split(';'):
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
