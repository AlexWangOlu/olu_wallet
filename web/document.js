const params=new URLSearchParams(location.search);
// Layout coordinates are independent of the runtime texture resolution.
const canvas=document.querySelector('canvas'),g=canvas.getContext('2d');
const kind=new URLSearchParams(location.search).get('kind')||'driver';
let data={},photo=null,txd='',last='';
const ink='#181819',blue=kind==='state'?'#194b48':'#152f65',red='#922820';
function text(value,x,y,size,color=ink,max=640,font='Arial',weight='normal'){
 g.save();g.font=`${weight} ${size}px ${font}`;g.fillStyle=color;
 printInk(g,String(value||'—'),x,y,max,size,data.impressions?.[`${x}:${y}`]);g.restore();
}
function field(key,value,x,y,valueX,width,sz=20,color=ink){text(key,x,y,15,blue,valueX-x-3,'Arial','bold');text(value,valueX,y,sz,color,width)}
function date(v){return (v||'').replace(/^(\d{4})-(\d\d)-(\d\d)$/,'$2/$3/$1')}
function portrait(x,y,w,h){
 const fault=data.impressions?.portrait;
 g.save();g.beginPath();g.rect(x,y,w,h);g.clip();
 function drawPhoto(){
   if(!photo?.naturalWidth){text('PORTRAIT',x+15,y+h*.53,17,'#7d8182',w-30,'Georgia');return}
   const scale=Math.max(w/photo.naturalWidth,h/photo.naturalHeight);
   const dw=photo.naturalWidth*scale,dh=photo.naturalHeight*scale;
   g.filter=WalletPrintLooks[data.photoFilter]||'none';
   g.drawImage(photo,x+(w-dw)/2,y+(h-dh)*.37,dw,dh);
 }
 if(!fault){drawPhoto();g.restore();return}
 const offset=fault.amount*fault.direction;
 const sx=x+w*fault.position,sy=y+h*fault.position;
 if(fault.amount>=8){g.fillStyle='#ded5bf';g.fillRect(x,y,w,h)}
 switch(fault.effect){
   case 'split':
     drawPhoto();g.save();g.beginPath();
     if(fault.vertical){g.rect(sx,y,x+w-sx,h);g.clip();g.translate(0,offset*1.8)}
     else{g.rect(x,sy,w,y+h-sy);g.clip();g.translate(offset*1.8,0)}
     drawPhoto();g.restore();g.filter='none';g.fillStyle='rgba(246,233,205,.8)';
     if(fault.vertical)g.fillRect(sx,y,fault.amount*.28,h);
     else g.fillRect(x,sy,w,fault.amount*.28);
     break;
   case 'tilt':
     g.translate(sx,sy);g.rotate(offset*.009);
     g.transform(1,0,offset*.012,1,0,0);g.translate(-sx,-sy);drawPhoto();
     break;
   case 'crop':
     g.translate(sx,sy);
     g.scale(1+fault.amount*(fault.vertical ? .009 : .035),1+fault.amount*(fault.vertical ? .035 : .009));
     g.translate(-sx+(fault.vertical?0:offset),-sy+(fault.vertical?offset:0));drawPhoto();
     break;
   case 'band':
     drawPhoto();g.filter='none';g.globalAlpha=Math.min(.7,.1+fault.amount*.045);
     g.fillStyle=fault.direction>0?'#f4e3bd':'#73516b';
     if(fault.vertical)g.fillRect(sx,y,fault.amount*2,h);
     else g.fillRect(x,sy,w,fault.amount*2);
     break;
 }
 g.restore();
}
function licence(){
 const dl=kind==='driver',name=[data.first,data.last].filter(Boolean).join(' '), birth=date(data.birth),no=data.number;
 portrait(20,73,211,280);
 if(birth){g.save();g.globalAlpha=.59;text(birth.replace(/\D/g,'').slice(0,5),64,314,40,'#ece9ee',140,'Arial');g.restore()}
 field(dl?'DL':'ID',no,248,106,278,220,25,red);
 field('EXP',date(data.expiry),248,159,286,207,23,red);
 field('LN',data.last?.toUpperCase(),248,188,277,220,24);
 field('FN',data.first?.toUpperCase(),248,215,277,213,23);
 text('LOS SANTOS',248,239,16);text('SAN ANDREAS',248,257,16);
 field('DOB',birth,248,284,290,201,24);
 field('STAT',data.status,248,305,294,178,16);
 field(dl?'CLASS':'TYPE',dl?data.vehicleClass:'STATE ID',510,137,569,107,17);
 field(dl?'END':'REG',dl?data.endorsements:'SA',510,159,555,119,16);
 text(birth?.replace(/\D/g,''),551,304,23,ink,115);
 text(name,29,396,32,'#161624',274,'"Segoe Script", cursive','italic');
 field('SEX',data.sex,318,365,355,57,17);field('HAIR',data.hair,429,365,474,63,17);field('EYES',data.eyes,550,365,601,69,17);
 field('HGT',data.height,318,387,358,65,17);field('WGT',data.weight,429,387,477,67,17);
 field('DD',no,318,413,351,205,14);text('SAN ANDREAS RP',574,392,12,blue,108,'Arial','bold');text('NOT A LEGAL ID',574,411,12,ink,108);
}
function social(){
 const name=[data.first,data.last].filter(Boolean).join(' ');g.textAlign='center';
 text(data.number,349,200,39,'#1a191c',459,'Arial','bold');
 text('THIS NUMBER HAS BEEN ESTABLISHED FOR',349,220,15,'#182a50',432,'Georgia','bold');
 text(name.toUpperCase(),349,265,34,'#18181b',440,'Arial','bold');
 text(name,349,346,43,'#1f2330',371,'"Segoe Script", cursive','italic');
 g.strokeStyle='#252e48';g.lineWidth=1.4;g.beginPath();g.moveTo(115,357);g.lineTo(583,357);g.stroke();
 text('SIGNATURE    ·    SAN ANDREAS RP',349,377,13,'#182b51',399,'Georgia','bold');g.textAlign='left';
}
function render(){if(data.side==='back'||params.get('side')==='back'){drawReverse(g,kind,data,WalletUI.text);return}g.setTransform(canvas.width/699,0,0,canvas.height/438,0,0);g.textAlign='left';g.fillStyle='#f3f1ea';g.fillRect(0,0,699,438);g.fillStyle=kind==='social'?'#21364c':'#382e2a';g.fillRect(0,0,699,64);text('SAN ANDREAS   /   '+({social:'SOCIAL REGISTER',driver:'DRIVER LICENSE',state:'RESIDENT IDENTIFICATION'}[kind]),24,40,23,'#fff',650,'Georgia','bold');g.fillStyle='#aa845a';g.fillRect(0,64,699,4);if(kind==='social')social();else licence()}

window.addEventListener('message',({data:m})=>{if(!m||m.kind!==kind)return;const key=JSON.stringify(m);if(key!==last){last=key;data=m;WalletUI.language(m.lang||params.get("lang")||"en").then(render);render()}const src=kind!=='social' && /^data:image\/(?:webp|jpeg);base64,[A-Za-z0-9+/=]+$/.test(m.portrait||'') ? m.portrait : /^\w+$/.test(m.txd||'') ? `https://nui-img/${m.txd}/${m.txd}` : '';
 if(src===txd)return;txd=src;photo=null;render();if(!src)return;
 const img=new Image();img.onload=()=>{if(src===txd){photo=img;render()}};img.onerror=()=>{if(src===txd)txd=''};img.src=src});render();

WalletUI.language(params.get('lang')||'en').then(render);
if(params.get('surface')==='wallet'){
 fetch(`https://olu_wallet/walletFaceReady`,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({kind,side:params.get("side")})}).catch(()=>{});
}
