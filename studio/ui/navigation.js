function mountWalletNavigation(rail,select){
 const buttons=[...rail.querySelectorAll('[data-tab]')],controller=new AbortController();
 for(const [i,b] of buttons.entries()){
  b.addEventListener('click',()=>select(b.dataset.tab),{signal:controller.signal});
  b.addEventListener('keydown',e=>{let d={ArrowRight:1,ArrowLeft:-1}[e.key];if(d){e.preventDefault();buttons[(i+d+buttons.length)%buttons.length].focus()}},{signal:controller.signal});
 }
 return {update(tab){for(const b of buttons)b.classList.toggle('active',b.dataset.tab===tab)},destroy(){controller.abort()}};
}