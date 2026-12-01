'use strict';
const menu=document.querySelector('#menu'),nav=document.querySelector('#nav');menu.addEventListener('click',()=>{const open=nav.classList.toggle('open');menu.setAttribute('aria-expanded',String(open))});nav.querySelectorAll('a').forEach(a=>a.addEventListener('click',()=>{nav.classList.remove('open');menu.setAttribute('aria-expanded','false')}));

// Pages that were cut into shorter ones (1 Dec 2026) carry a map of the anchors that moved: an old link such as
// part.html#s15 is sent on to the page that now holds section 15.
(function(){var m=document.getElementById('moved');if(!m||location.hash.length<2)return;try{var t=JSON.parse(m.textContent)[decodeURIComponent(location.hash.slice(1))];if(t)location.replace(new URL(t+location.hash,location.href).href)}catch(e){}})();
