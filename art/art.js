/* ---------- colour ---------- */
const K='#1f1c17',C='#fbf8f0',SK='#8cbf4f',SD='#6f9f3a',Y='#f2c230';
const rgb=h=>[1,3,5].map(i=>parseInt(h.slice(i,i+2),16));
const mix=(a,b,t)=>{const x=rgb(a),y=rgb(b);return '#'+x.map((v,i)=>Math.round(v+(y[i]-v)*t).toString(16).padStart(2,'0')).join('')};
const lum=h=>{const c=rgb(h).map(v=>{v/=255;return v<=.03928?v/12.92:((v+.055)/1.055)**2.4});return .2126*c[0]+.7152*c[1]+.0722*c[2]};
const con=(a,b)=>{const x=lum(a),y=lum(b);return (Math.max(x,y)+.05)/(Math.min(x,y)+.05)};
const textOn=bg=>con(bg,K)>=con(bg,C)?K:C;
/* ---------- the goblins (sample data, made up) ---------- */
const eye=(x,y,px=x,py=y+1)=>`<circle cx="${x}" cy="${y}" r="9.5" fill="${C}" stroke="${K}" stroke-width="4"/><circle cx="${px}" cy="${py}" r="4.2" fill="${K}"/>`;
const ln=(d,w=6,c=K)=>`<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const sh=(d,f,w=6)=>`<path d="${d}" fill="${f}" stroke="${K}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const ci=(x,y,r,f,w=6)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${f}" stroke="${K}" stroke-width="${w}"/>`;
const HEAD='M64 20C88 20 98 38 98 60C98 88 82 108 64 108C46 108 30 88 30 60C30 38 40 20 64 20Z';
const speech=(f,i)=>sh('M-34 -30H34Q41 -30 41 -23V9Q41 16 34 16H-4L-20 32V16H-34Q-41 16 -41 9V-23Q-41 -30 -34 -30Z',f)+i;
const faceDot=(f,i)=>ci(0,0,33,f)+i;
const GL={
 egg:sh('M-36 6C-40 -22 -12 -34 6 -28C30 -34 42 -10 35 8C37 28 10 36 -8 29C-26 33 -35 20 -36 6Z','#fff')+ci(0,-1,13,Y),
 bread:sh('M-29 -6C-44 -30 -18 -37 0 -34C18 -37 44 -30 29 -6V31H-29Z','#dba566')+ln('M-10 -14L-2 -6M8 -16L14 -8',5),
 avocado:sh('M0 -39C16 -39 18 -16 27 2C38 26 20 40 0 40C-20 40 -38 26 -27 2C-18 -16 -16 -39 0 -39Z','#c3dc78')+ci(0,13,13,'#8a5a2b'),
 barbell:ln('M-46 0H46',13)+ln('M-46 0H46',4,'#cfd3d6')+sh('M-32 -26h13v52h-13zM19 -26h13v52h-13z','#59626a')+sh('M-44 -15h11v30h-11zM33 -15h11v30h-11z','#59626a'),
 kettle:ln('M-15 -6C-28 -42 28 -42 15 -6',12)+ln('M-15 -6C-28 -42 28 -42 15 -6',2,'#8d979e')+ci(0,14,25,'#59626a')+ln('M-11 7C-8 0 -3 -2 2 -2',5,'#cfd3d6'),
 dumbbell:`<g transform="rotate(-32)">${ln('M-20 0H20',14)}${ln('M-20 0H20',4,'#cfd3d6')}${sh('M-38 -20h19v40h-19zM19 -20h19v40h-19z','#59626a')}</g>`,
 shoe:sh('M-38 -20C-30 -12 -20 -14 -14 -20C-6 -2 14 -2 32 4C42 8 42 18 40 22H-38Z','#e66a4e')+ln('M-38 22H40',9)+ln('M-2 -4L4 -11M9 1L14 -6',5),
 mat:sh('M-40 -8H18V24H-40Z','#8bbbd8')+ci(20,8,19,'#b7d9ea')+ln('M20 8C26 4 30 12 22 16C12 18 10 4 20 0',4),
 book:sh('M0 -18C-12 -28 -30 -27 -41 -22V24C-30 18 -12 17 0 28C12 17 30 18 41 24V-22C30 -27 12 -28 0 -18Z','#fff')+ln('M0 -18V28',5)+ln('M-30 -8L-12 -6M-30 5L-12 7M12 -6L30 -8M12 7L30 5',4),
 calm:faceDot('#a9c7ee',ln('M-19 -6Q-12 2 -5 -6M5 -6Q12 2 19 -6M-13 11Q0 21 13 11',5)),
 hopeful:faceDot(Y,`<circle cx="-12" cy="-7" r="4.5" fill="${K}"/><circle cx="12" cy="-7" r="4.5" fill="${K}"/>`+sh('M-15 6H15C13 23 -13 23 -15 6Z','#fff',5)),
 tired:faceDot('#c9b6e0',ln('M-20 -4H-6M6 -4H20M-10 15Q0 9 10 15',5)+ln('M-20 -12L-6 -15M20 -12L6 -15',4)),
 yes:speech('#bfe0a0',ln('M-15 -7L-4 4L17 -18',8)),
 no:speech('#f3b3ab',ln('M-12 -19L12 5M12 -19L-12 5',8)),
 partly:speech('#f7dd8c',ln('M-18 -5Q-9 -17 0 -7T18 -9',8)),
 step1:sh('M-36 28V6H36V28Z','#bfe0a0'),
 step2:sh('M-38 30V8H0V-14H38V30Z','#f7dd8c'),
 step3:sh('M-40 32V14H-13V-6H13V-26H40V32Z','#f3b3ab'),
 think:sh('M-22 16C-42 16 -42 -10 -24 -11C-22 -34 12 -36 18 -18C40 -22 46 10 26 16Z','#fff')+ci(-18,30,5,'#fff',5)+ln('M-12 -4H0M8 -4H14',5),
 wait:sh('M-20 -33H20C20 -11 5 -7 5 0C5 7 20 11 20 33H-20C-20 11 -5 7 -5 0C-5 -7 -20 -11 -20 -33Z','#fff')+`<path d="M-13 28C-8 12 8 12 13 28ZM-11 -18H11C8 -10 3 -8 0 -4C-3 -8 -8 -10 -11 -18Z" fill="${Y}"/>`+ln('M-27 -35H27M-27 35H27',8),
 bag:ln('M-13 -10C-13 -37 13 -37 13 -10',6)+sh('M-27 -12H27L33 34H-33Z','#f0a072')+ln('M-10 8Q0 18 10 8',5),
 anchor:ci(0,-27,8,C)+ln('M0 -19V34M-16 -8H16M-32 10C-30 28 -14 35 0 35C14 35 30 28 32 10',8),
 spark:sh('M0 -39C5 -11 11 -5 39 0C11 5 5 11 0 39C-5 11 -11 5 -39 0C-11 -5 -5 -11 0 -39Z',Y),
 flag:sh('M-20 -32H32L19 -14L32 4H-20Z','#dd5a4d')+ln('M-20 -35V38',8),
 mail:sh('M-38 -24H38V26H-38Z','#fff')+ln('M-38 -22L0 8L38 -22',6),
 half:ci(0,0,31,'#fff')+`<path d="M0 -28A28 28 0 0 1 0 28Z" fill="#5db3b3"/>`+ci(0,0,31,'none')+ln('M0 -31V31',5),
 bird:sh('M-40 12C-26 6 -24 -24 4 -24C18 -24 24 -16 26 -9L41 -4L26 4C22 26 -14 34 -40 12Z','#8bbbd8')+sh('M-14 2C-4 -10 10 -4 8 8C0 16 -12 14 -14 2Z','#b7d9ea',5)+`<circle cx="14" cy="-11" r="3.6" fill="${K}"/>`,
};
const TOOL={
 macro:[62,80,ln('M88 74Q98 60 108 62M88 78Q104 72 112 76M86 82Q98 86 106 92',11)+ln('M88 74Q98 60 108 62M88 78Q104 72 112 76M86 82Q98 86 106 92',5,'#4f8a2c')+sh('M20 88Q52 62 84 66Q94 72 90 86Q60 102 20 88Z','#ef7d1a')+ln('M44 77L48 84M62 71L67 80',4)],
 iron:[64,82,ln('M24 82H104',14)+ln('M24 82H104',5,'#cfd3d6')+sh('M22 66h12v32h-12ZM94 66h12v32h-12Z','#59626a')+sh('M10 73h12v18h-12ZM106 73h12v18h-12Z','#59626a')],
 habit:[66,81,ln('M38 80L56 97L94 66',19)+ln('M38 80L56 97L94 66',9,C)],
 mood:[64,82,sh('M36 82a28 28 0 0 1 28 -28v56a28 28 0 0 1 -28 -28Z',SK)+sh('M92 82a28 28 0 0 0 -28 -28v56a28 28 0 0 0 28 -28Z','#a9c7ee')+ln('M46 76Q51 70 56 76M72 78H81M48 90Q54 98 64 97Q74 88 81 95',5)],
 gumption:[64,89,sh('M34 68H94Q100 68 100 74V92Q100 98 94 98H60L46 112V98H34Q28 98 28 92V74Q28 68 34 68Z',C)+[48,64,80].map(x=>`<circle cx="${x}" cy="83" r="5" fill="${K}"/>`).join('')],
 freedom:[64,84,ln('M50 82H104M90 82V94M102 82V92',15)+ln('M50 82H104M90 82V94M102 82V92',6,Y)+ci(38,82,15,Y)+ci(38,82,5,C,4)],
 shoppin:[66,81,sh('M36 74L52 64H96Q101 64 101 69V94Q101 99 96 99H52L36 89Q31 81 36 74Z',C)+`<circle cx="50" cy="81.5" r="5" fill="${K}"/>`+ln('M66 76H88M66 87H82',5)],
 wavelength:[64,84,ln('M22 84Q32 62 43 84T64 84T85 84T106 84',17)+ln('M22 84Q32 62 43 84T64 84T85 84T106 84',7,C)],
};
const EYES={
 macro:eye(50,52,50,54)+eye(78,52,78,54),iron:eye(50,52,50,54)+eye(78,52,78,54),habit:eye(50,52)+eye(78,52),
 mood:ln('M41 54Q50 43 59 54')+eye(80,53,80,56),
 gumption:eye(50,50)+eye(78,50)+ln('M41 36Q49 30 57 35M71 35Q79 30 87 36',5),
 freedom:ln('M41 52Q50 61 59 52M69 52Q78 61 87 52'),shoppin:eye(50,52,52,54)+eye(78,52,80,54),wavelength:eye(50,52)+eye(78,52)};
const HAT={
 macro:sh('M41 27V9C26 8 25 -14 42 -13C46 -28 82 -28 86 -13C103 -14 102 8 87 9V27Q64 18 41 27Z','#fff')+ln('M41 13Q64 6 87 13',5),
 iron:sh('M33 41Q64 27 95 41L90 23Q64 9 38 23Z','#e5484d')+ln('M39 32Q64 19 89 32',4.5,'#fff'),
 habit:ln('M64 21V2',7)+sh('M64 6C46 6 38 -8 38 -17C56 -19 64 -6 64 6Z','#6cb846')+sh('M64 2C64 -12 74 -22 92 -22C92 -8 82 2 64 2Z','#6cb846'),
 mood:ci(86,-4,13,Y)+sh('M40 16C24 17 23 -4 38 -5C40 -22 66 -22 69 -9C86 -12 92 14 76 16Z','#bcd6f2'),
 gumption:sh('M34 28L64 -17L94 28Q64 15 34 28Z','#fff')+sh('M26 29Q64 9 102 29L95 38Q64 24 33 38Z','#fff')+ln('M64 -14V15',4),
 freedom:`<g transform="translate(66 3) scale(.62)">${GL.bird}</g>`,
 shoppin:sh('M84 27Q116 22 120 36Q104 40 90 35Z','#2f6fa8')+sh('M35 34C33 4 95 4 93 34Q64 22 35 34Z','#4a8fcb')+ln('M64 11V25',4),
 wavelength:sh('M34 32C28 4 58 -20 86 -6C102 3 98 22 83 20C88 8 74 3 67 11C61 21 76 28 94 32Q64 18 34 32Z','#66b9ea')+ln('M42 20C44 4 62 -8 80 0',5,'#fff'),
};
const GOB={
 macro:{n:'Macro Goblin',stage:'Beige',c:'#cbb68e',big:'1,420',lab:'calories',line:'4 things logged today',btn:'Log food',empty:'Nothing logged yet today',q:'How’s my food today?',a:'Four things logged so far.',door:'Your food log',
  s:[['egg','86 g','protein',.8],['bread','150 g','carbs',1],['avocado','52 g','fat',.45]]},
 iron:{n:'Iron Goblin',stage:'Orange',c:'#d9822b',big:'2 of 3',lab:'lifts done',line:'Shoulder press is next',btn:'Record this lift',empty:'No workout lined up',eb:'Past workouts',q:'Where am I in my workout?',a:'Two lifts down, one to go.',door:'Your workouts',
  s:[['barbell','95 lb','squat',1],['kettle','60 lb','row',.7],['dumbbell','40 lb','press',.4]]},
 habit:{n:'Habit Goblin',stage:'Orange',c:'#d9822b',big:'2 of 3',lab:'done today',line:'Reading, whenever you like',btn:'Check one off',empty:'Nothing due today',q:'What’s due today?',a:'Three today, two done.',door:'Your habits',
  s:[['shoe','Done','walk',.8],['mat','Done','stretch',.8],['book','Open','read',.8]]},
 mood:{n:'Mood Goblin',stage:'Purple',c:'#6b4c9a',big:'7',lab:'check-ins',line:'This week, in your own words',btn:'Check in',empty:'No check-ins this week yet',q:'Show me my week in moods',a:'Seven check-ins this week.',door:'Your check-ins',
  s:[['calm','4 times','calm',1],['hopeful','3 times','hopeful',.7],['tired','2 times','tired',.4]]},
 gumption:{n:'Gumption Goblin',stage:'Red',c:'#b5362e',big:'8',lab:'asks tried',line:'Next: ask for a book tip',btn:'I asked',empty:'No asks yet. Draw one?',eb:'Draw an ask',q:'What’s my next brave ask?',a:'Ask someone for a book tip.',door:'Your brave asks',
  s:[['yes','3','said yes',.7],['no','4','said no',1],['partly','1','partly',.3]]},
 freedom:{n:'Freedom Goblin',stage:'Teal',c:'#2a8c8c',g:'#1f7272',big:'3',lab:'waiting',line:'No hurry on any of them',btn:'Open one',empty:'Nothing waiting',eb:'Note a moment',q:'Anything waiting in my log?',a:'Three, and no hurry.',door:'Your private log',
  s:[['mail','2','noted',.6],['half','1','under way',.3],['bird','5','settled',1]]},
 shoppin:{n:'Shoppin’ Goblin',stage:'Orange',c:'#d9822b',big:'6',lab:'on the list',line:'One is ready to decide',btn:'Add something',empty:'Nothing on the list',q:'What’s on my wishlist?',a:'Six things, one ready to decide.',door:'Your wishlist',
  s:[['think','3','thinking',.9],['wait','2','waiting',.6],['bag','1','ready',.3]]},
 wavelength:{n:'Wavelength Goblin',stage:'Yellow',c:'#e0b52a',big:'Rising',lab:'phase 1 of 6',line:'Three words for this phase',btn:'Next phase',empty:'Pick a phase to start',eb:'Start at Rising',q:'What does Rising look like?',a:'Here are three words for Rising.',door:'The Wavelength catalog',
  s:[['anchor','Beige','commitment',.8],['spark','Purple','inspiration',.8],['flag','Red','leading',.8]]},
};
const IDS=Object.keys(GOB);
let uid=0;
/* ---------- shapes ---------- */
const P2=(cx,cy,r,a)=>[cx+r*Math.cos(a),cy+r*Math.sin(a)].map(v=>v.toFixed(1)).join(' ');
const polar=(cx,cy,f,n=72)=>'M'+Array.from({length:n},(_,i)=>{const a=i/n*2*Math.PI;return P2(cx,cy,f(a),a)}).join('L')+'Z';
const rpoly=(pts,q)=>{const n=pts.length;let d='';pts.forEach((p,i)=>{const a=pts[(i+n-1)%n],b=pts[(i+1)%n],t=(u,v)=>{const L=Math.hypot(v[0]-u[0],v[1]-u[1]);return [u[0]+(v[0]-u[0])*q/L,u[1]+(v[1]-u[1])*q/L]};const s=t(p,a),e=t(p,b);d+=(i?'L':'M')+s.map(v=>v.toFixed(1)).join(' ')+'Q'+p.map(v=>v.toFixed(1)).join(' ')+' '+e.map(v=>v.toFixed(1)).join(' ')});return d+'Z'};
const circ=(x,y,r)=>`M${x-r} ${y}a${r} ${r} 0 1 1 ${2*r} 0a${r} ${r} 0 1 1 ${-2*r} 0Z`;
const SHAPE={
 macro:(x,y,r)=>{const D=Math.PI/180,p=(a,k=1)=>P2(x,y,r*k,a*D),s=r*.17;return `M${p(-8)}A${r} ${r} 0 1 1 ${p(-66)}A${s} ${s} 0 0 0 ${p(-52,.86)}A${s} ${s} 0 0 0 ${p(-33,.8)}A${s} ${s} 0 0 0 ${p(-8)}Z`},
 iron:(x,y,r)=>rpoly(Array.from({length:8},(_,i)=>{const a=(i+.5)*Math.PI/4;return [x+r*1.06*Math.cos(a),y+r*1.06*Math.sin(a)]}),r*.2),
 habit:(x,y,r)=>polar(x,y,a=>r*(.9+.14*Math.abs(Math.cos(4*a))),160),
 mood:(x,y,r)=>polar(x,y,a=>r*(1+.05*Math.sin(2*a+.5)+.03*Math.sin(3*a+1.2))),
 gumption:(x,y,r)=>{const D=Math.PI/180;return `M${P2(x,y,r,112*D)}A${r} ${r} 0 1 0 ${P2(x,y,r,146*D)}L${P2(x,y,r*1.28,137*D)}Z`.replace(/A(\S+) (\S+) 0 1 0/,'A$1 $2 0 1 0')},
 freedom:(x,y,r)=>`M${x-r*.9} ${y-r*.08}A${r*.9} ${r*.9} 0 0 1 ${x+r*.9} ${y-r*.08}V${y+r*.76}Q${x+r*.9} ${y+r*.98} ${x+r*.68} ${y+r*.98}H${x-r*.68}Q${x-r*.9} ${y+r*.98} ${x-r*.9} ${y+r*.76}Z`,
 shoppin:(x,y,r)=>rpoly([[x-r*.5,y-r],[x+r*.5,y-r],[x+r*.92,y-r*.55],[x+r*.92,y+r*.98],[x-r*.92,y+r*.98],[x-r*.92,y-r*.55]],r*.2),
 wavelength:(x,y,r)=>polar(x,y,a=>r*(.97+.055*Math.sin(6*a)),120),
};
/* ---------- parts ---------- */
const ground=(g,o,night)=>{const c=GOB[g].g||GOB[g].c,D='#14120f';let bg,hill=null;
 if(night&&o.night==='chat')bg='#262624';
 else if(night&&o.night==='dim'){bg={stage:mix(c,D,.68),wash:mix(c,D,.82),paper:'#1a1815',hill:mix(c,D,.84)}[o.ground];if(o.ground==='hill')hill=mix(c,D,.55)}
 else{bg={stage:c,wash:mix(c,'#ffffff',.74),paper:'#f6f1e7',hill:mix(c,'#ffffff',.76)}[o.ground];if(o.ground==='hill')hill=c}
 return {bg,hill,top:textOn(bg),low:textOn(hill||bg),dark:lum(bg)<.12}};
const FONT={typed:["'Courier Prime',ui-monospace,monospace",700,.88],round:["'Baloo 2',ui-rounded,system-ui,sans-serif",700,1.06],sans:["Figtree,system-ui,sans-serif",700,1],hand:["Grandstander,ui-rounded,system-ui,sans-serif",700,1]};
const T=(o,x,y,s,t,f,a='middle',w)=>`<text x="${x}" y="${y}" font-size="${(s*FONT[o.type][2]).toFixed(1)}" font-family="${FONT[o.type][0]}" font-weight="${w||FONT[o.type][1]}" fill="${f}" text-anchor="${a}">${t}</text>`;
const wrap=(t,n)=>{const L=[''];t.split(' ').forEach(w=>{if((L.at(-1)+' '+w).trim().length>n&&L.at(-1))L.push(w);else L[L.length-1]=(L.at(-1)+' '+w).trim()});return L};
const face=(g,o,cx,cy,s)=>`<g transform="translate(${cx-64*s} ${cy-64*s}) scale(${s})">`+sh('M36 52L6 30Q8 62 36 74Z',SK)+sh('M92 52L122 30Q120 62 92 74Z',SK)+`<path d="M32 58L17 45Q19 58 32 65ZM96 58L111 45Q109 58 96 65Z" fill="${SD}"/>`+sh(HEAD,SK)+(g==='mood'?sh('M64 20C88 20 98 38 98 60C98 88 82 108 64 108Z','#a9c7ee'):'')+EYES[g]+(o.tell==='hat'?HAT[g]:'')+'</g>';
const tool=(g,x,y,s)=>`<g transform="translate(${x-TOOL[g][0]*s} ${y-TOOL[g][1]*s}) scale(${s})">${TOOL[g][2]}</g>`;
const glyph=(k,x,y,s)=>`<g transform="translate(${x} ${y}) scale(${s})">${GL[k]}</g>`;
const icon=(g,x,y,z)=>{const s=z/128;return `<g transform="translate(${x} ${y}) scale(${s})"><rect width="128" height="128" rx="26" fill="${GOB[g].c}"/>${face(g,{tell:'icon'},64,64,1)}${g==='mood'?ln('M41 76Q46 92 64 92M64 92Q82 76 88 92',8):TOOL[g][2]}</g>`};
const bub=(g,o,gr,x,y,r,{main=0,dash=0}={})=>{const d=main&&o.tell==='shape'?SHAPE[g](x,y,r):circ(x,y,r),c=GOB[g].c,sw=main?6:5,id='b'+(++uid);
 if(dash)return `<path d="${d}" fill="${mix(y>420&&gr.hill?gr.hill:gr.bg,gr.top===C?'#ffffff':K,.08)}" stroke="${gr.top}" stroke-width="4" stroke-dasharray="3 12" stroke-linecap="round"/>`;
 if(o.bubble==='soap')return `<radialGradient id="${id}" cx=".38" cy=".3" r=".78"><stop offset="0" stop-color="#fff"/><stop offset=".62" stop-color="${mix(c,'#ffffff',.86)}"/><stop offset="1" stop-color="${mix(c,'#ffffff',.42)}"/></radialGradient><path d="${d}" fill="url(#${id})" fill-opacity=".94" stroke="#fff" stroke-width="2.5"/><path d="M${P2(x,y,r*.82,-2.75)}A${r*.82} ${r*.82} 0 0 1 ${P2(x,y,r*.82,-1.9)}" fill="none" stroke="#fff" stroke-width="${r*.09}" stroke-linecap="round"/><circle cx="${x+r*.62}" cy="${y+r*.55}" r="${r*.05}" fill="#fff"/>`;
 const f=(o.ground==='stage'||gr.dark)?C:mix(c,'#ffffff',.55);
 if(o.bubble==='flat')return `<path d="${d}" fill="${f}"/>`;
 if(o.bubble==='sticker')return `<path d="${d}" transform="translate(0 ${r*.07})" fill="${K}" stroke="${K}" stroke-width="${r*.15}" stroke-linejoin="round" opacity=".2"/><path d="${d}" fill="${mix(c,'#ffffff',.72)}" stroke="#fff" stroke-width="${r*.15}" stroke-linejoin="round"/>`;
 return `<path d="${d}" fill="${C}" stroke="${K}" stroke-width="${sw}" stroke-linejoin="round"/>`};
const mascot=(g,o,x,y,r)=>o.face==='peek'?face(g,o,x,y-r-r*.02,r/86):o.face==='hold'?face(g,o,x,y-r*1.02,r/62):'';
const hands=(g,o,x,y,r)=>{if(o.face!=='hold')return '';const h=(s)=>[-.3,-.06,.18].map(a=>`<ellipse cx="${x+s*r*Math.cos(a)*.98}" cy="${y+r*Math.sin(a)*.98-r*.1}" rx="${r*.17}" ry="${r*.105}" fill="${SK}" stroke="${K}" stroke-width="5"/>`).join('');return h(-1)+h(1)};
const inMain=(g,o,x,y,r,{num=1,k=1}={})=>{const q=GOB[g];
 const fit=Math.min(r*.5,r*2.65/Math.max(q.big.length,3))*k;
 return num?tool(g,x,y-r*.36,r/112)+T(o,x,y+r*.33,fit,q.big,K)+(o.words==='bare'?'':T(o,x,y+r*.62,Math.max(r*.17,12),q.lab,K,'middle',600)):tool(g,x,y,r/72)};
const M=(i,s)=>`<g class="m" style="--i:${i}">${s}</g>`;
const buddy=(g,o,gr,x,y,r)=>o.face==='own'?M(4,bub(g,o,gr,x,y,r)+`<clipPath id="k${++uid}"><circle cx="${x}" cy="${y}" r="${r-3}"/></clipPath><g clip-path="url(#k${uid})">${face(g,o,x,y+r*(o.tell==='hat'?.3:.08),r/(o.tell==='hat'?68:58))}</g>`):'';
const nameBar=(g,o,gr)=>o.face==='badge'?icon(g,18,24,44)+T(o,74,53,19,GOB[g].n,gr.top,'start'):T(o,342,42,19,GOB[g].n.split(' ')[0],gr.top,'end')+T(o,342,62,19,'Goblin',gr.top,'end');
const pill=(o,gr,x,y,w,h,t)=>{const dk=gr.low===C;return `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${h/2}" fill="${dk?C:K}"/>`+T(o,x+w/2,y+h/2+6.5,18,t,dk?K:C)};
const bgFill=(g,o,gr,w,h,k=1)=>`<rect width="${w}" height="${h}" fill="${gr.bg}"/>`+(o.tell==='pattern'?`<g opacity=".2">${Array.from({length:40},(_,i)=>{const r=Math.floor(i/4),c=i%4;return r*78*k>h+40?'':tool(g,(30+c*104+(r%2?52:0))*k,(26+r*78)*k,.44*k)}).join('')}</g>`:'')+(gr.hill?`<path d="M0 ${h*.66}Q${w*.5} ${h*.56} ${w} ${h*.66}V${h}H0Z" fill="${gr.hill}"/>`:'');
/* ---------- screens, all 360 x 640 ---------- */
const lab2=(o,x,y,a,b,f)=>o.words==='bare'?'':T(o,x,y,17,a,f)+T(o,x,y+17,14,b,f,'middle',600);
function dash(g,o,night=0,empty=0){const q=GOB[g],gr=ground(g,o,night);let s=bgFill(g,o,gr,360,640)+nameBar(g,o,gr);
 const btn=empty?(q.eb||q.btn):q.btn,line=empty?q.empty:q.line,say=empty||o.words==='one';
 const mini=(i,x,y,r,z=.9)=>M(i+1,bub(g,o,gr,x,y,r,{dash:empty})+(empty?'':glyph(q.s[i][0],x,y,r/50*z*.74)));
 const big=(x,y,r,op)=>M(0,mascot(g,o,x,y,r)+bub(g,o,gr,x,y,r,{main:1,dash:empty})+(empty?`<g opacity=".55">${tool(g,x,y,r/72)}</g>`:inMain(g,o,x,y,r,op))+hands(g,o,x,y,r));
 const lift=o.face==='hold'?14:0;
 if(o.layout==='hero'){s+=big(180,248+lift,112-lift*.6);s+=buddy(g,o,gr,296,132,36);
  [66,180,294].forEach((x,i)=>{s+=mini(i,x,430,44);if(!empty)s+=lab2(o,x,494,q.s[i][1],q.s[i][2],gr.low)});
  if(say)s+=T(o,180,empty?520:547,20,line,gr.low);s+=pill(o,gr,40,566,280,52,btn)}
 else if(o.layout==='scene'){s+=big(132,236+lift,98-lift*.5);s+=buddy(g,o,gr,48,392,36);
  const pos=[[292,144,42],[298,266,46],[208,376,40]];pos.forEach(([x,y,r],i)=>{s+=mini(i,x,y,r);
   if(!empty&&o.words!=='bare'){const t=q.s[i][1]+' '+q.s[i][2],w=Math.max(t.length*7.6+18,60),tx=Math.min(x-w/2,350-w);s+=`<rect x="${tx}" y="${y+r-8}" width="${w}" height="25" rx="8" fill="#fff" stroke="${K}" stroke-width="${o.bubble==='ink'?3:0}"/>`+T(o,tx+w/2,y+r+9.500,13,t,K)}});
  const cf=gr.dark?'#30302e':'#ffffff',cg={low:textOn(cf)};s+=`<path d="M0 482Q0 454 28 454H332Q360 454 360 482V640H0Z" fill="${cf}"/>`+(say?T(o,180,512,25*(line.length>24?.86:1),line,textOn(cf)):T(o,180,512,25,q.big+' '+q.lab,textOn(cf)))+pill(o,cg,24,544,312,54,btn)}
 else if(o.layout==='cluster'){s+=big(146,226+lift,100-lift*.5);s+=buddy(g,o,gr,302,250,34);
  const pos=[[262,376,48,18],[96,408,44,18],[300,146,38,12]];q.s.map((v,i)=>[v,i]).sort((a,b)=>b[0][3]-a[0][3]).forEach(([v,i],n)=>{const [x,y,b,e]=pos[n],r=b+e*v[3];
   s+=M(n+1,bub(g,o,gr,x,y,r,{dash:empty})+(empty?'':glyph(v[0],x,y-(o.words==='bare'?0:r*.26),r/50*(o.words==='bare'?.7:.46))+(o.words==='bare'?'':T(o,x,y+r*.4,Math.min(r*.31,16),v[1],K)+T(o,x,y+r*.67,Math.max(Math.min(r*.24,r*3/v[2].length),9.5),v[2],K,'middle',600))))});
  if(say)s+=T(o,180,526,20,line,gr.low);s+=pill(o,gr,40,556,280,52,btn)}
 else{s+=M(0,mascot(g,o,180,206+lift,72)+bub(g,o,gr,180,206+lift,78,{main:1,dash:empty})+tool(g,180,206+lift,78/78)+hands(g,o,180,206+lift,78));s+=buddy(g,o,gr,284,140,34);
  if(empty)s+=T(o,180,338,22,line,gr.top);else s+=T(o,180,336,40*(q.big.length>5?.9:1),q.big+(q.big.length<4?' '+q.lab:''),gr.top)+(o.words==='bare'?'':T(o,180,362,17,q.big.length<4?(say?line:''):q.lab,gr.top,'middle',600));
  [66,186,306].forEach((x,i)=>{s+=mini(i,x,440,50);if(!empty)s+=lab2(o,x,512,q.s[i][1],q.s[i][2],gr.low)});s+=pill(o,gr,40,562,280,52,btn)}
 return svg(s,360,640,(empty?'Empty screen for ':'')+q.n)}
function door(g,o,night=0){const q=GOB[g],gr=ground(g,o,night);let s=bgFill(g,o,gr,360,640);
 const oo=o.face==='badge'?o:Object.assign({},o,{face:o.face==='own'?'peek':o.face});
 if(o.face==='badge')s+=M(0,bub(g,o,gr,180,250,112,{main:1})+icon(g,118,188,124));
 else s+=M(0,mascot(g,oo,180,266,104)+bub(g,o,gr,180,266,104,{main:1})+tool(g,180,268,104/72)+hands(g,oo,180,266,104));
 s+=T(o,180,446,30,q.n,gr.low)+T(o,180,474,18,q.door,gr.low,'middle',600)+pill(o,gr,40,516,280,54,'Sign in');return svg(s,360,640,'Sign-in page for '+q.n)}
function cardIn(g,o,night){const q=GOB[g],gr=ground(g,o,night),W=328,H=316;let s=`<clipPath id="c${++uid}"><rect width="${W}" height="${H}" rx="22"/></clipPath><g clip-path="url(#c${uid})">`+bgFill(g,o,gr,W,H);
 const x=86,y=140,r=62;if(o.face==='badge')s+=icon(g,280,12,36);
 s+=M(0,mascot(g,o,x,y,r)+bub(g,o,gr,x,y,r,{main:1})+inMain(g,o,x,y,r,{k:1})+hands(g,o,x,y,r));
 if(o.face==='own')s+=buddy(g,o,gr,286,40,28);
 const L=wrap(o.words==='one'?q.line:q.big+' '+q.lab,o.type==='typed'?12:13);L.forEach((t,i)=>s+=T(o,166,(L.length>2?118:130)+i*26,20,t,gr.top,'start'));
 [4,112,220].forEach((mx,i)=>{const gx=o.words==='bare'?mx+52:mx+26;s+=M(i+1,bub(g,o,gr,gx,230,20)+glyph(q.s[i][0],gx,230,.29));if(o.words!=='bare')s+=T(o,mx+51,228,13,q.s[i][1],gr.low,'start')+T(o,mx+51,242,q.s[i][2].length>8?10:12,q.s[i][2],gr.low,'start',600)});
 s+=pill(o,gr,14,260,206,42,q.btn)+T(o,264,287,16,'Open',gr.low)+ln('M291 288L300 279M292.500 279H300V286.500',2.200,gr.low);
 return s+'</g>'}
function chat(g,o,night=0){const q=GOB[g],bg=night?'#262624':'#ffffff',tx=night?'#ecebe6':'#22211f',mu=night?'#30302e':'#f0eee6',f="system-ui,-apple-system,'Segoe UI',Roboto,sans-serif",t=(x,y,z,s,a='start',c=tx)=>`<text x="${x}" y="${y}" font-size="${z}" font-family="${f}" fill="${c}" text-anchor="${a}">${s}</text>`;
 const w=q.q.length*7.9+30;return svg(`<rect width="360" height="640" fill="${bg}"/>${t(180,42,15,'Your AI chat','middle')}<rect x="${344-w}" y="72" width="${w}" height="42" rx="20" fill="${mu}"/>${t(344-w/2,98,16,q.q,'middle')}<g transform="translate(16 134)">${cardIn(g,o,night)}</g>${t(18,482,16,q.a)}<rect x="16" y="576" width="328" height="46" rx="23" fill="${mu}"/>${t(36,604,15,'Reply…','start',night?'#a5a39b':'#6b6a64')}`,360,640,q.n+' inside an AI chat')}
const svg=(s,w,h,l='')=>`<svg viewBox="0 0 ${w} ${h}" role="img" aria-label="${l}">${s}</svg>`;
/* fragments for single questions */
const FR={
 bubble:(g,o)=>{const gr=ground(g,o,0);return svg(bgFill(g,o,gr,360,270)+M(0,bub(g,o,gr,134,136,100,{main:1})+inMain(g,o,134,136,100))+M(1,bub(g,o,gr,292,76,46)+glyph(GOB[g].s[0][0],292,76,.62))+M(2,bub(g,o,gr,286,194,46)+glyph(GOB[g].s[1][0],286,194,.62)),360,270)},
 face:(g,o)=>{const gr=ground(g,o,0),y=o.face==='hold'?230:214,r=o.face==='hold'?84:98;return svg(bgFill(g,o,gr,360,330)+(o.face==='badge'?icon(g,18,18,50)+T(o,82,50,21,GOB[g].n,gr.top,'start'):'')+M(0,mascot(g,o,180,y,r)+bub(g,o,gr,180,y,r,{main:1})+inMain(g,o,180,y,r)+hands(g,o,180,y,r))+buddy(g,o,gr,296,92,42),360,330)},
 tell:(g,o)=>{let s='';['iron','habit','shoppin'].forEach((k,i)=>{const gr=ground(k,o,0),oo=Object.assign({},o,{face:o.face==='own'?'peek':o.face});s+=`<g transform="translate(${i*122} 0)"><clipPath id="t${++uid}"><rect width="116" height="190" rx="16"/></clipPath><g clip-path="url(#t${uid})">${bgFill(k,o,gr,116,190,.5)}${o.face==='badge'?bub(k,o,gr,58,92,46,{main:1})+icon(k,33,67,50):mascot(k,oo,58,104,42)+bub(k,o,gr,58,104,42,{main:1})+tool(k,58,105,.56)+hands(k,oo,58,104,42)}${T(o,58,176,14.500,GOB[k].n.split(' ')[0],gr.low)}</g></g>`});return svg(s,360,190)},
 type:(g,o)=>{const gr=ground(g,o,0),q=GOB[g];return svg(bgFill(g,Object.assign({},o,{tell:'icon'}),gr,360,236)+T(o,180,82,58,q.big,gr.top)+T(o,180,112,20,q.lab,gr.top,'middle',600)+T(o,180,152,20,q.line,gr.top)+pill(o,gr,50,172,260,48,q.btn),360,236)},
};
FR.motion=FR.bubble;

if(typeof module!=='undefined')module.exports={K,C,SK,SD,Y,mix,GL,TOOL,EYES,HAT,GOB,IDS,ground,dash,cardIn,chat,door,face,tool,glyph,icon,bub,svg,PICKS:{"layout":"hero","tell":"hat","bubble":"sticker","face":"peek","ground":"hill","type":"round","words":"one","motion":"bob","night":"dim","home":"site","private":"titles","offer":"once"}};
