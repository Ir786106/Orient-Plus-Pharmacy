// Search runs entirely in the browser; input is never sent anywhere.
const input=document.querySelector('[data-category-search]');
if(input){const cards=[...document.querySelectorAll('[data-category]')];const status=document.querySelector('[data-results]');const filter=()=>{const q=input.value.trim().toLocaleLowerCase();let n=0;cards.forEach(c=>{const matched=c.textContent.toLocaleLowerCase().includes(q);c.hidden=!matched;if(matched)n++;});status.textContent=String(n)+' / '+String(cards.length);};input.addEventListener('input',filter);filter();}
