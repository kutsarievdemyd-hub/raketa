import json
d=json.load(open('base.json'))
kit='\n'.join('\t{ "%s", 5, %s },'%(k.replace('/','_'),', '.join('%.3f'%x for x in v[:6])) for k,v in sorted(d.items()))
src=open('harbor.src.lua').read().replace('--KIT--',kit)
open('/home/user/raketa/throw-an-anchor/src/Harbor.lua','w').write(src)
