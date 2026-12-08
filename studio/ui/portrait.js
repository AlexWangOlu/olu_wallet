// Only local game portraits or embedded raster images enter the encoder. No remote URLs.
addEventListener('message',async ({data:m})=>{
 if(!Number.isInteger(m?.portraitJob))return;
 let image=false;try{
  if(typeof m.image!=='string'||!(/^(data:image\/(png|jpeg|webp);base64,|https:\/\/nui-img\/\w+\/\w+$)/).test(m.image))throw Error();
  const img=new Image();img.src=m.image;await img.decode();const c=document.createElement('canvas');c.width=c.height=192;
  const g=c.getContext('2d');g.fillStyle='#e3ddd3';g.fillRect(0,0,192,192);g.drawImage(img,0,0,192,192);image=c.toDataURL('image/jpeg',.8);
 }catch{}await fetch(`https://${GetParentResourceName()}/portraitReady`,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({id:m.portraitJob,image})});
});
