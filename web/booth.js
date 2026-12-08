'use strict';
// Dialogue and portrait states are driven by the client session; only a filter key goes back on save.
const booth = (()=>{
 const moods={get normal(){return WalletUI.text('ui_booth_1')},get happy(){return WalletUI.text('ui_booth_2')},get smug(){return WalletUI.text('ui_booth_3')},get aiming(){return WalletUI.text('ui_booth_4')},get angry(){return WalletUI.text('ui_booth_5')},get stressed(){return WalletUI.text('ui_booth_6')},get sulk(){return WalletUI.text('ui_booth_7')},get excited(){return WalletUI.text('ui_booth_8')}};
 const looks={get original(){return WalletUI.text('ui_booth_9')},get silver(){return WalletUI.text('ui_booth_10')},get soft(){return WalletUI.text('ui_booth_11')},get warm(){return WalletUI.text('ui_booth_12')}};
 let page='',title='',kind=null,mood='normal',locked=true,filter='original',serial=0,pending=false;
 const el=id=>document.getElementById(id);
 const axes=['pan','lift','zoom']; let work=null,dirty=false;
 const values=()=>Object.fromEntries(axes.map(k=>[k,Number(el(k).value)]));
 function flush(){if(work)return work;const t=serial;
   work=(async()=>{while(dirty&&page==='live'&&t===serial){dirty=false;const r=await call('studioDesk',{op:'frame',...values()});if(!r?.ok&&t===serial)throw Error('frame')}})().finally(()=>{if(t===serial)work=null});return work}
 function adjust(){if(page!=='live'||pending)return;dirty=true;flush().catch(()=>toast(WalletUI.text('ui_booth_13')))}
 for(const k of axes)el(k).addEventListener('input',adjust);
 el('centerLens').onclick=()=>{el('pan').value=el('lift').value=0;el('zoom').value=100;adjust()};
 function reset(){serial++;work=null;dirty=false;pending=false;page='';el('labStatus').hidden=el('conversation').hidden=el('studioScene').hidden=true;el('proofImage').removeAttribute('src');el('proofImage').hidden=true;}
 function buttons(parent,entries,selected){parent.replaceChildren();for (const [label,action,value] of entries){const b=document.createElement('button');b.type='button';b.className='btn';b.textContent=label;b.dataset.booth=action;if(value)b.dataset.value=value;if(selected!==undefined)b.setAttribute('aria-pressed',String(value===selected));parent.appendChild(b)}}
 function talk(selected){kind=selected||null;el('clerkTitle').textContent=title+WalletUI.text('ui_booth_14');el('speech').textContent=kind?`${WalletUI.text('ui_booth_15_0')}${kinds[kind]}. ${kind==='social'?WalletUI.text('ui_booth_16'):WalletUI.text('ui_booth_17')}`:WalletUI.text('ui_booth_18');
 const choices=kind?[[WalletUI.text('ui_booth_19'),'issue'],...(kind==='social'?[]:[[WalletUI.text('ui_booth_20'),'compose']]),[WalletUI.text('ui_booth_21'),'back']]:[...Object.entries(kinds).map(([k,v])=>[v,'choose',k]),[WalletUI.text('ui_booth_22'),'compose'],[WalletUI.text('ui_booth_23'),'exit']];buttons(el('answers'),choices)}
 function controls(){const proof=page==='proof';el('studioScene').classList.toggle('review',proof);el('plateTitle').textContent=proof?WalletUI.text('ui_booth_24'):WalletUI.text('ui_booth_25');el('plateMeta').textContent=proof?WalletUI.text('ui_proof_meta'):'1 : 1';el('toolsTitle').textContent=proof?WalletUI.text('ui_booth_26'):WalletUI.text('ui_booth_27');el('lens').hidden=el('poseLock').hidden=proof;el('poseLock').textContent=locked?WalletUI.text('ui_booth_28'):WalletUI.text('ui_booth_29');el('poseLock').setAttribute('aria-pressed',String(locked));buttons(el('picker'),Object.entries(proof?looks:moods).map(([k,v])=>[v,proof?'look':'mood',k]),proof?filter:mood);buttons(el('photoActions'),proof?[[WalletUI.text('ui_booth_30'),'retake'],[kind?WalletUI.text('ui_booth_31'):WalletUI.text('ui_booth_32'),'save']]:[[WalletUI.text('ui_booth_33'),'shutter']]);el('photoActions').lastElementChild.classList.add('primary');el('proofImage').style.filter=WalletPrintLooks[filter]}
 function show(mode,data={}){reset();page=mode;if(mode==='dialogue'){title=data.title;el('conversation').hidden=false;talk();return}if(mode==='exposing')return;if(mode==='developing'){el('labStatus').hidden=false;return}
 kind=data.kind||null;mood=data.mood||'normal';if(mode==='live'){locked=data.locked!==false;for(const k of axes)el(k).value=data[k]??(k==='zoom'?100:0)}filter='original';el('studioScene').hidden=false;if(mode==='proof'){el('proofImage').src=data.image;el('proofImage').hidden=false}controls()}
 async function choose(op,value){if(op==='exit')return call('studioClose');if(pending)return;
 if(op==='choose'||op==='back')return talk(op==='choose'?value:null);if(op==='look'){filter=value;controls();return}
 const payload=op==='issue'?{op:'collect',kind}:op==='compose'?{op,kind}:op==='save'?{op,filter}:op==='lock'||op==='mood'?{op:'pose',mood:op==='mood'?value:mood,locked:op==='lock'?!locked:locked}:{op};
 const ticket=serial;pending=true;try{if(work)await work;if(ticket!==serial)return;const r=await call('studioDesk',payload);if(ticket!==serial)return;if(!r?.ok)return toast(r?.error||WalletUI.text('ui_booth_34'));if(payload.op==='pose'){mood=payload.mood;locked=payload.locked;controls()}}finally{if(ticket===serial)pending=false}}
 document.addEventListener('click',e=>{const b=e.target.closest('[data-booth]');if(b)choose(b.dataset.booth,b.dataset.value).catch(()=>toast(WalletUI.text('ui_booth_35')))});
 return {reset,show};
})();
