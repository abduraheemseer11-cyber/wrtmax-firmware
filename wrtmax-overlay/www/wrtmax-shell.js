(function(){
  var path=location.pathname.split('/').pop()||'index.asp';
  var d=document;
  function ready(f){d.readyState!='loading'?f():d.addEventListener('DOMContentLoaded',f)}
  ready(function(){
    d.title='WrtMax';
    // ---- Login page ----
    if(/Main_Login/i.test(path)||d.querySelector('input[type=password]')&&!d.querySelector('.navbar')){
      d.body.classList.add('wm-login');
      var im=d.createElement('img');im.src='/logo.png';im.className='wm-logo';d.body.insertBefore(im,d.body.firstChild);
      return;
    }
    // ---- Default landing: Quick Setup ----
    try{ if(/^(index\.asp)?$/i.test(path)&&!sessionStorage.getItem('wm_landed')){sessionStorage.setItem('wm_landed','1');location.replace('/QuickSetup.asp');return;} }catch(e){}
    // ---- Top bar + drawer ----
    var top=d.createElement('div');top.id='wm-top';
    top.innerHTML='<button id="wm-btn" aria-label="Menu">\u2630</button><img src="/logo-small.png" alt=""><b>WrtMax</b>';
    d.body.insertBefore(top,d.body.firstChild);
    var M=[
     ['Quick Setup','/QuickSetup.asp'],
     ['Dashboard','/index.asp'],
     ['Status','/Main_WStatus_Content.asp'],
     ['System',null,[['Admin Password','/Advanced_System_Content.asp'],['Firmware Upgrade','/Advanced_FirmwareUpgrade_Content.asp'],['Backup / Restore','/Advanced_SettingBackup_Content.asp']]],
     ['Services',null,[['SNMP / Watchdog','/Advanced_Services_Content.asp'],['Scripts','/Advanced_Scripts_Content.asp']]],
     ['Network',null,[['LAN','/Advanced_LAN_Content.asp'],['Wireless 2.4G','/Advanced_Wireless2g_Content.asp'],['Wireless 5G','/Advanced_Wireless5g_Content.asp'],['Switch','/Advanced_Switch_Content.asp']]],
     ['Logout','/Logout.asp']
    ];
    var dr=d.createElement('div');dr.id='wm-drawer';
    M.forEach(function(m){
      if(!m[2]){var a=d.createElement('a');a.href=m[1];a.textContent=m[0];if(path&&m[1].slice(1)==path)a.className='act';dr.appendChild(a);return;}
      var g=d.createElement('div');g.className='grp';g.textContent=m[0]+' \u25BE';var sub=d.createElement('div');sub.className='sub';sub.style.display='none';
      m[2].forEach(function(s){var a=d.createElement('a');a.href=s[1];a.textContent=s[0];if(s[1].slice(1)==path){a.className='act';sub.style.display='block'}sub.appendChild(a)});
      g.onclick=function(){sub.style.display=sub.style.display=='none'?'block':'none'};
      dr.appendChild(g);dr.appendChild(sub);
    });
    d.body.appendChild(dr);
    var sc=d.createElement('div');sc.id='wm-scrim';d.body.appendChild(sc);
    function tg(){dr.classList.toggle('open');sc.classList.toggle('open')}
    d.getElementById('wm-btn').onclick=tg;sc.onclick=tg;
    // strip leftover ASUS/Padavan text nodes in headers/footers
    d.querySelectorAll('title,.footer,#footer').forEach(function(n){if(/asus|padavan/i.test(n.textContent))n.style.display='none'});
  });
})();
