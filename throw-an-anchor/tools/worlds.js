import {kitMaker} from './props.js';import {gates} from './worlds1.js';import {gates2,lamps} from './worlds2.js';
import {spans} from './worlds3.js';import {walls,hangs,marks} from './worlds4.js';
export function worldsP(){const {P,mk}=kitMaker(1);
for(const [p,o] of [['g',{...gates,...gates2}],['s',spans],['w',walls],['l',lamps],['h',hangs]])for(const id in o)o[id].forEach((f,i)=>f&&mk('z'+p+['','n','m','q'][i]+'_'+id,f));
for(const id in marks){mk('zm_'+id,marks[id]);P['zm_'+id].rotateX(-Math.PI/2)}
return P}
