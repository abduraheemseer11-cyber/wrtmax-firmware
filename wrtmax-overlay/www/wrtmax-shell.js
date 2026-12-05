(function(){
  var d=document, path=(location.pathname.split('/').pop()||'index.asp');
  function ready(f){d.readyState!='loading'?f():d.addEventListener('DOMContentLoaded',f)}

  /* Accept any UTF-8 SSID (emoji etc.) in the stock Padavan JS validators */
  function relaxSSID(){
    ['validate_string_ssid','validate_ssid','isSSID','is_ssid'].forEach(function(n){
      if(typeof window[n]==='function'&&!window[n].__wm){var f=function(){return true};f.__wm=1;window[n]=f}
    });
  }

  ready(function(){
    d.title='WrtMax';
    relaxSSID(); window.addEventListener('load',relaxSSID);

    /* ---- Login page ---- */
    if(/Main_Login/i.test(path)||(d.querySelector('input[type=password]')&&!d.querySelector('.navbar'))){
      d.body.classList.add('wm-login');
      var im=d.createElement('img');im.src='/logo.png';im.className='wm-logo';d.body.insertBefore(im,d.body.firstChild);
      return;
    }
    /* ---- Landing page = Quick Setup (once per browser session) ---- */
    try{ if(/^(index\.asp)?$/i.test(path)&&!sessionStorage.getItem('wm_landed')){sessionStorage.setItem('wm_landed','1');location.replace('/QuickSetup.asp');return;} }catch(e){}

    /* ---- Top bar ---- */
    var L=(window.WM_I18N&&WM_I18N.lang())||'en';
    var top=d.createElement('div');top.id='wm-top';
    top.innerHTML='<button id="wm-btn" aria-label="Menu">\u2630</button><img src="/logo-small.png" alt=""><b>WrtMax</b>'+
      '<span class="wm-lang" style="margin-left:auto"><a href="#" data-l="en"'+(L=='en'?' class="on"':'')+'>EN</a> | <a href="#" data-l="ar"'+(L=='ar'?' class="on"':'')+'>\u0639\u0631\u0628\u064a</a></span>';
    d.body.insertBefore(top,d.body.firstChild);
    top.querySelectorAll('.wm-lang a').forEach(function(a){a.onclick=function(e){e.preventDefault();if(window.WM_I18N)WM_I18N.set(a.getAttribute('data-l'))}});

    /* ---- Drawer ---- */
    var dr=d.createElement('div');dr.id='wm-drawer';d.body.appendChild(dr);
    var sc=d.createElement('div');sc.id='wm-scrim';d.body.appendChild(sc);
    function tg(){dr.classList.toggle('open');sc.classList.toggle('open')}
    d.getElementById('wm-btn').onclick=tg;sc.onclick=tg;

    function item(txt,href){var a=d.createElement('a');a.href=href;a.textContent=txt;if(href.replace(/^\//,'')==path)a.className='act';return a}
    function buildStatic(){
      dr.innerHTML='';
      [['Quick Setup','/QuickSetup.asp'],['Network Map','/index.asp'],['Wireless','/Advanced_Wireless_Content.asp'],['LAN','/Advanced_LAN_Content.asp'],
       ['WAN','/Advanced_WAN_Content.asp'],['Firewall','/Advanced_Firewall_Content.asp'],['Administration','/Advanced_System_Content.asp'],['System Log','/Main_LogStatus_Content.asp'],['Logout','/Logout.asp']
      ].forEach(function(m){dr.appendChild(item(m[0],m[1]))});
    }
    buildStatic();

    /* Rebuild the drawer from Padavan's own menu (so every stock option is reachable), then hide the stock menu */
    var tries=0;
    function scrape(){
      var best=null,bc=1e9;
      d.querySelectorAll('ul,div,nav,table').forEach(function(el){
        if(el.closest('#wm-top,#wm-drawer'))return;
        if(!el.closest('[class*=nav],[id*=nav],[class*=menu],[id*=menu],header'))return;
        var n=0;el.querySelectorAll('a[href]').forEach(function(a){if(/\.(asp|htm)/i.test(a.getAttribute('href')))n++});
        if(n>=6&&n<bc){best=el;bc=n}
      });
      if(!best){ if(++tries<6)setTimeout(scrape,600); return; }
      var seen={},list=[];
      best.querySelectorAll('a[href]').forEach(function(a){
        var h=a.getAttribute('href'),t=(a.textContent||'').replace(/\s+/g,' ').trim();
        if(!/\.(asp|htm)/i.test(h)||!t||seen[h])return; seen[h]=1; list.push([t,h.charAt(0)=='/'?h:'/'+h]);
      });
      if(list.length<5)return;
      dr.innerHTML=''; dr.appendChild(item('Quick Setup','/QuickSetup.asp'));
      list.forEach(function(m){dr.appendChild(item(m[0],m[1]))});
      if(!seen['Logout.asp']&&!seen['/Logout.asp'])dr.appendChild(item('Logout','/Logout.asp'));
      best.style.display='none';
      if(window.WM_I18N)WM_I18N.init();
    }
    window.addEventListener('load',function(){setTimeout(scrape,500)});
    if(window.WM_I18N)WM_I18N.init();
    d.querySelectorAll('title,.footer,#footer').forEach(function(n){if(/asus|padavan/i.test(n.textContent))n.style.display='none'});
  });
})();
