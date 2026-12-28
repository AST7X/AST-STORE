/* Pages boutique/ : cache les produits retirés et met les prix à jour (table catalog, réglée dans admin.html) */
(function(){var C=window.AST_CONFIG||{};if(!C.SB_URL||!window.fetch)return;
fetch(C.SB_URL+"/rest/v1/catalog?select=id,d",{headers:{apikey:C.SB_KEY,Authorization:"Bearer "+C.SB_KEY}}).then(function(r){return r.ok?r.json():[]}).then(function(rows){
rows.forEach(function(r){var d=r.d||{},a=document.querySelector('.c[data-id="'+(+r.id)+'"]');if(!a)return;
if(d.hide){a.remove();return}
var b=a.querySelector("b"),g=a.querySelector(".go");if(d.out){b.textContent="Épuisé";g.textContent="Voir"}
else if(+d.pr>0&&+a.getAttribute("data-pr")>0)b.textContent=String(Math.round(+d.pr)).replace(/\B(?=(\d{3})+$)/g," ")+" FCFA"})}).catch(function(){})})();
