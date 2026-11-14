/* Arranque: el idioma del configurador (?lang=, el ultimo elegido o el del navegador) decide cual de los dos programas se carga
   (el mismo codigo con los textos en espanol o en ingles; build.sh los mete los dos en la pagina). */
(function(){
  var q = new URLSearchParams(location.search).get('lang'), s = null;
  try{ s = localStorage.getItem('c6d_lang'); }catch(e){}
  var ok = function(x){ return x === 'es' || x === 'en'; };
  var lang = ok(q) ? q : ok(s) ? s : (/^es/i.test(navigator.language || '') ? 'es' : 'en');
  window.C6D_LANG = lang;
  document.documentElement.lang = lang;
  if(lang === 'en'){
    document.title = 'Camera6DOF Configurator';
    document.querySelectorAll('[data-en]').forEach(function(e){ e.textContent = e.getAttribute('data-en'); });
  }
  document.querySelectorAll('#nxLang button').forEach(function(b){
    b.setAttribute('aria-pressed', String(b.getAttribute('data-lang') === lang));
    b.addEventListener('click', function(){
      var l = b.getAttribute('data-lang'); if(l === lang) return;
      try{ localStorage.setItem('c6d_lang', l); }catch(e){}
      var u = new URL(location.href); u.searchParams.delete('lang'); if(!ok(s) && !window.localStorage) u.searchParams.set('lang', l);
      location.href = u.href;
    });
  });
  var sc = document.createElement('script');
  sc.textContent = document.getElementById('js-' + lang).textContent;
  document.body.appendChild(sc);
})();
