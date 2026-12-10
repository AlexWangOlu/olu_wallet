// Apply the stored fault only to its named field. Each caller owns its canvas save/restore.
function printInk(g, label, x, y, max, size, fault) {
  if (!fault) { g.fillText(label,x,y,max); return; }
  g.save();
  g.translate(x,y);
  const offset=fault.direction*fault.amount;
  switch(fault.effect){
    case 'double':
      g.save();g.globalAlpha=.48;g.fillStyle='#995564';
      g.fillText(label,fault.vertical ? offset*.25 : offset,fault.vertical ? offset : offset*.25,max);g.restore();
      break;
    case 'shift':
      g.translate(fault.vertical ? 0 : offset,fault.vertical ? offset : 0);
      break;
    case 'skew':
      g.transform(1,0,offset*.023,1,0,0);
      break;
    case 'fade': {
      // Remove a horizontal strip from this ink layer without erasing the stock below it.
      const seam=-size*(.15+.65*fault.position), gap=fault.amount*.55;
      g.beginPath();g.rect(-699,-438,1398,438+seam);
      g.rect(-699,seam+gap,1398,438);g.clip();break;
    }
  }
  g.fillText(label,0,0,max);g.restore();
}
// Code 39 for the fictional print-run serial only. Never encode identity fields,
// SSNs, verification status or the press tier. The server remains authoritative.
const folioBars = [0x034,0x121,0x061,0x160,0x031,0x130,0x070,0x025,0x124,0x064];
function printFolio(g, record, plate, ink) {
  const digits = /^WS(\d{1,12})$/.exec(record.printRef || '')?.[1];
  const value = digits ? digits.padStart(6,'0') : plate;
  const symbols=[0x094,...Array.from(value,d=>folioBars[Number(d)]),0x094];
  const unit=Math.min(1.72,211/(symbols.length*13-1)); let x=31;
  g.fillStyle=ink;
  for(const mask of symbols){for(let bit=8;bit>=0;bit--){const w=unit*((mask>>bit&1)?2:1);if(bit%2===0)g.fillRect(x,302,w,24);x+=w}x+=unit}
  g.font='11px monospace';g.fillText(digits?'WS  '+value:'SA  /  '+plate,31,340);
}
function insetContact(g,civil){
  // Shallow stamped contacts: single shadow under the laminate, no raised badge.
  g.save();g.translate(210,249);const w=40,h=31;g.beginPath();g.roundRect(0,0,w,h,5);
  const metal=g.createLinearGradient(0,0,w,h);(civil?['#8c9b98','#d5dcd1','#a3b0a6']:['#af9765','#e3d5ac','#b49b67']).forEach((v,i)=>metal.addColorStop(i/2,v));
  g.fillStyle=metal;g.fill();g.strokeStyle=civil?'#7e8d83':'#998455';g.lineWidth=1;g.stroke();g.clip();
  g.strokeStyle='rgba(68,60,42,.64)';g.lineWidth=.85;g.beginPath();
  for(const [x,s] of [[0,1],[40,-1]]){g.moveTo(x,8);g.lineTo(x+s*10,8);g.lineTo(x+s*15,2);g.lineTo(x+s*15,0);g.moveTo(x,16);g.lineTo(x+s*11,16);g.moveTo(x,24);g.lineTo(x+s*10,24);g.lineTo(x+s*15,30);g.moveTo(x+s*11,8);g.lineTo(x+s*11,24)}
  g.stroke();g.restore();
}
/* One print surface: the city vignette is an ink plate, not a photo tile. */
const reversePlates = new Map();
function plateFor(kind) {
  if (!reversePlates.has(kind)) {
    const img=new Image(); reversePlates.set(kind,img);
    img.onload=()=>render();img.src=`textures/sa-reverse-${kind}.webp`;
  }
  return reversePlates.get(kind);
}
function drawReverse(g,kind,r,t) {
  const civil=kind==='state',registry=kind==='social';
  const navy=registry?'#263c67':'#213c65',ink='#323843',faint=registry?'#6a7a96':'#78766f';
  const paper=registry?'#e7eaec':civil?'#f1f0e4':'#f5efdf';
  const line=(x,y,X,Y,c,w=1)=>{g.strokeStyle=c;g.lineWidth=w;g.beginPath();g.moveTo(x,y);g.lineTo(X,Y);g.stroke()};
  const text=(s,x,y,sz,face='Georgia',weight=400,col=ink,max=650,area)=>{g.fillStyle=col;g.font=`${weight} ${sz}px ${face}`;printInk(g,String(s||'—'),x,y,max,sz,r.impressions?.[area])};
  g.save();g.setTransform(g.canvas.width/699,0,0,g.canvas.height/438,0,0);g.textAlign='left';g.fillStyle=paper;g.fillRect(0,0,699,438);
  // A fixed paper grain, cached once per stock rather than regenerated on every redraw.
  if(!drawReverse.paper){const sheet=document.createElement('canvas');sheet.width=sheet.height=128;const p=sheet.getContext('2d'),pixels=p.createImageData(128,128);let seed=23;for(let i=0;i<pixels.data.length;i+=4){seed=(Math.imul(seed,1664525)+1013904223)>>>0;pixels.data.set([75,61,44,(seed>>>28)],i)}p.putImageData(pixels,0,0);drawReverse.paper=sheet}
  g.fillStyle=g.createPattern(drawReverse.paper,'repeat');g.fillRect(0,0,699,438);
  // Fine woven edges: blue letterpress for the paper register, muted gold on laminated stock.
  const edge=registry?'#8c9bb1':civil?'#babda3':'#cbb991';
  for(const bottom of [false,true])for(let j=0;j<19;j++){
    g.beginPath();for(let x=7;x<693;x+=2){let y=12+j*.46+5*Math.sin(x*.048+j*.32)+1.8*Math.sin(x*.096-j*.35);if(bottom)y=438-y;if(x===7)g.moveTo(x,y);else g.lineTo(x,y)}g.lineWidth=.48;g.strokeStyle=edge;g.stroke();
  }
  for(const inset of [6,9]){g.strokeStyle=edge;g.lineWidth=.7;g.strokeRect(inset,inset,699-2*inset,438-2*inset)}
  // Blind impression: small light/shadow offset on the masthead, no floating panels.
  const name=registry?'Social Register':'San Andreas';text(name,30,68,43,'Georgia',600,'#fffdf3');text(name,29,67,43,'Georgia',600,navy);
  g.textAlign='right';text(t('back_'+kind),670,48,18,'Georgia',600,navy,310,'backTitle');text(registry?'S.A.   •   SERIES 09':civil?'S.A.   •   SERIES 01':'S.A.   •   SERIES 06',670,69,10,'Georgia',600,faint);g.textAlign='left';
  line(29,84,670,84,navy,1.25);line(29,87,670,87,edge,.7);
  if(registry){ // Fine paired blue rules and corner fans echo the face's banknote border.
    for(const dx of [14,685])line(dx,25,dx,412,'#546788',.9);
    for(const x of [18,681])for(const y of [24,414])for(let i=0;i<9;i++){
      const sx=x<100?1:-1,sy=y<100?1:-1;g.beginPath();g.moveTo(x,y);g.quadraticCurveTo(x+sx*(6+i*2),y+sy*(4+i),x+sx*(2+i),y+sy*(14+i*2));g.strokeStyle=edge;g.lineWidth=.6;g.stroke();
    }
  }
  const img=plateFor(kind);if(img.complete&&img.naturalWidth){g.save();g.globalCompositeOperation='multiply';g.drawImage(img,238,100,446,219);g.restore()}
  text(t('back_holder'),31,126,12,'Arial',700,navy);text([r.first,r.last].filter(Boolean).join(' '),30,159,25,'Georgia',500,ink,248,'backHolder');
  line(31,169,253,169,edge,.8);text(t('back_ref'),31,199,12,'Arial',700,navy);
  const ref=String(r.number||'—').slice(-4);
  text('SA  ·  '+ref,31,226,23,'monospace',500,registry?navy:'#854e42',235,'backRef');
  text(t('back_issued'),31,264,12,'Arial',700,navy);text(r.issued,31,291,19,'Georgia',500,ink,226);
  printFolio(g,r,registry?'09':civil?'01':'06',registry?navy:'#292c33');if(!registry)insetContact(g,civil);
  g.textAlign='center';text(t('plate_'+kind),467,327,13,'Georgia','italic',faint,382,'backCaption');g.textAlign='left';line(30,349,670,349,edge,.9);
  text(t('back_note_'+kind),30,377,15,'Georgia',400,ink,637);text('LOS SANTOS     •     SAN ANDREAS',30,408,11,'Georgia',600,navy);
  g.textAlign='right';text(t('back_fiction'),668,408,11,'Arial',500,faint,188);g.restore();
}
