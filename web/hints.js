(() => {
  const rail=document.createElement('aside');
  rail.id='wallet-controls';
  rail.hidden=true;
  document.body.append(rail);
  window.addEventListener('message',({data})=>{
    if(!data || !Object.prototype.hasOwnProperty.call(data,'walletControls'))return;
    const hint=data.walletControls;
    rail.replaceChildren();
    rail.hidden=!hint;
    if(!hint)return;
    const title=document.createElement('div');
    title.className='wc-title';title.textContent=hint.title;rail.append(title);
    for(const row of hint.rows){
      const label=document.createElement('span');label.className='wc-action';label.textContent=row.label;
      const group=document.createElement('span');group.className='wc-keys';
      for(const value of row.keys){
        const key=document.createElement(value==='/'||value==='+'?'span':'kbd');
        key.textContent=value;group.append(key);
      }
      rail.append(label,group);
    }
  });
})();
