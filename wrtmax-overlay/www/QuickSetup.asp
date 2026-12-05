<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">
<html xmlns="http://www.w3.org/1999/xhtml">
<head>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>WrtMax - Quick Setup</title>
<link rel="stylesheet" href="/wrtmax.css"><script src="/wrtmax-i18n.js"></script><script src="/wrtmax-shell.js"></script>
<style>
#qs{max-width:900px;margin:18px auto;padding:0 12px;font-family:Arial,Helvetica,sans-serif}
.card{background:#fff;border-radius:12px;padding:18px;margin-bottom:16px;box-shadow:0 2px 10px rgba(36,18,66,.12)}
.card h2{margin:0 0 12px;font-size:18px;color:#241242}
.modes{display:grid;grid-template-columns:repeat(auto-fit,minmax(170px,1fr));gap:12px}
.mode{border-radius:12px;color:#fff;padding:22px 12px;text-align:center;cursor:pointer;font-weight:700;border:4px solid transparent;transition:transform .15s}
.mode:hover{transform:translateY(-2px)} .mode small{display:block;font-weight:400;opacity:.9;margin-top:4px}
.mode.sel{border-color:#241242;box-shadow:0 0 0 3px #fff inset}
.m-pppoe{background:#FF5A5F}.m-ap{background:#2ECC71}.m-wds{background:#2980B9}.m-mesh{background:#9B59B6}
.tabs{display:flex;gap:6px;flex-wrap:wrap;margin-bottom:14px}
.tabs button{flex:1;min-width:110px;padding:10px;border:0;border-radius:8px;background:#e6ddf3;color:#241242;font-weight:700;cursor:pointer}
.tabs button.on{background:#3B1E6D;color:#fff}
.pane{display:none}.pane.on{display:block}
.row{display:flex;flex-wrap:wrap;align-items:center;margin:9px 0;gap:8px}
.row label{width:220px;font-weight:600;color:#241242}
.row input[type=text],.row input[type=password],.row select{flex:1;min-width:180px;padding:9px;border:1px solid #c9b8e6;border-radius:6px;font-size:14px}
.mm{display:none}.mm.on{display:block}
.save{background:#3B1E6D;color:#fff;border:0;border-radius:8px;padding:12px 28px;font-size:16px;font-weight:700;cursor:pointer}
.save:hover{background:#241242}.hint{font-size:12px;color:#6b5a85}
.sw{position:relative;width:48px;height:26px;display:inline-block}.sw input{opacity:0;width:0;height:0}
.sw span{position:absolute;inset:0;background:#bbb;border-radius:26px;transition:.2s}.sw span:before{content:"";position:absolute;height:20px;width:20px;left:3px;top:3px;background:#fff;border-radius:50%;transition:.2s}
.sw input:checked+span{background:#3B1E6D}.sw input:checked+span:before{transform:translateX(22px)}
</style>
<script>
var N={}; // current values from nvram
<%
  /* Padavan ASP: nvram_get_x(sid, name) prints the value */
%>
function V(k){return ({
 mode:"<% nvram_get_x("", "wrtmax_mode"); %>",lan_ip:"<% nvram_get_x("", "wrtmax_lan_ip"); %>",lan_mask:"<% nvram_get_x("", "wrtmax_lan_mask"); %>",
 ssid2:"<% nvram_get_x("", "wrtmax_ssid2"); %>",ssid5:"<% nvram_get_x("", "wrtmax_ssid5"); %>",ch2:"<% nvram_get_x("", "wrtmax_ch2"); %>",ch5:"<% nvram_get_x("", "wrtmax_ch5"); %>",
 guests:"<% nvram_get_x("", "wrtmax_guests"); %>",wifi_pw_enable:"<% nvram_get_x("", "wrtmax_wifi_pw_enable"); %>",wifi_pw:"<% nvram_get_x("", "wrtmax_wifi_pw"); %>",
 pppoe_user:"<% nvram_get_x("", "wrtmax_pppoe_user"); %>",pppoe_pass:"<% nvram_get_x("", "wrtmax_pppoe_pass"); %>",pppoe_dns:"<% nvram_get_x("", "wrtmax_pppoe_dns"); %>",pppoe_nodhcp:"<% nvram_get_x("", "wrtmax_pppoe_nodhcp"); %>",
 vlan_id:"<% nvram_get_x("", "wrtmax_vlan_id"); %>",wds_mode:"<% nvram_get_x("", "wrtmax_wds_mode"); %>",wds_mac:"<% nvram_get_x("", "wrtmax_wds_mac"); %>",wds_ssid:"<% nvram_get_x("", "wrtmax_wds_ssid"); %>",
 wds_enc:"<% nvram_get_x("", "wrtmax_wds_enc"); %>",wds_key:"<% nvram_get_x("", "wrtmax_wds_key"); %>",mesh_type:"<% nvram_get_x("", "wrtmax_mesh_type"); %>",
 reset_lock:"<% nvram_get_x("", "wrtmax_reset_lock"); %>",smart_rf:"<% nvram_get_x("", "wrtmax_smart_rf"); %>",dhcp_server_mac:"<% nvram_get_x("", "wrtmax_dhcp_server_mac"); %>"})[k]||"";}
var CH5=[36,40,44,48,52,56,60,64,100,104,108,112,116,120,124,128,132,136,140,149,153,157,161,165];
var MODE='ap';
function $(i){return document.getElementById(i)}
function fillSel(){var s=$('wrtmax_ch5');CH5.forEach(function(c){var o=document.createElement('option');o.value=o.text=c;s.appendChild(o)});
 var s2=$('wrtmax_ch2');for(var i=1;i<=13;i++){var o=document.createElement('option');o.value=o.text=i;s2.appendChild(o)}}
function pickMode(m){MODE=m;$('wrtmax_mode').value=m;
 ['pppoe','ap','wds','mesh'].forEach(function(x){$('c-'+x).className='mode m-'+x+(x==m?' sel':'');
  var e=document.querySelectorAll('.mm-'+x);for(var i=0;i<e.length;i++)e[i].className='row mm-'+x+' mm'+(x==m?' on':'')});
 // WAN/LAN field visibility
 var show=function(cls,on){var e=document.querySelectorAll(cls);for(var i=0;i<e.length;i++)e[i].style.display=on?'':'none'};
 show('.only-ap',m!='pppoe'); show('.only-wds',m=='wds'||m=='mesh');
 $('cur').innerHTML='Current mode: <b>'+({pppoe:'PPPoE Dial-up',ap:'Access Point',wds:'WDS Bridge',mesh:'MESH System'})[m]+'</b>';}
function tab(n){['t0','t1','t2','t3'].forEach(function(t,i){$(t).className='pane'+(i==n?' on':'');$('b'+i).className=(i==n?'on':'')})}
function load(){fillSel();
 var set=function(id,k){var e=$(id);if(e){if(e.type=='checkbox')e.checked=V(k)=='1';else if(V(k)!=='')e.value=V(k)}};
 [['wrtmax_lan_ip','lan_ip'],['wrtmax_lan_mask','lan_mask'],['wrtmax_ssid2','ssid2'],['wrtmax_ssid5','ssid5'],['wrtmax_ch2','ch2'],['wrtmax_ch5','ch5'],['wrtmax_guests','guests'],
  ['pw_en','wifi_pw_enable'],['wrtmax_wifi_pw','wifi_pw'],['wrtmax_pppoe_user','pppoe_user'],['wrtmax_pppoe_pass','pppoe_pass'],['wrtmax_pppoe_dns','pppoe_dns'],['nodhcp','pppoe_nodhcp'],
  ['wrtmax_vlan_id','vlan_id'],['wrtmax_wds_mode','wds_mode'],['wrtmax_wds_mac','wds_mac'],['wrtmax_wds_ssid','wds_ssid'],['wrtmax_wds_enc','wds_enc'],['wrtmax_wds_key','wds_key'],
  ['wrtmax_mesh_type','mesh_type'],['rl','reset_lock'],['srf','smart_rf'],['wrtmax_dhcp_server_mac','dhcp_server_mac']].forEach(function(p){set(p[0],p[1])});
 pickMode(V('mode')||'ap');tab(0)}
function ssidBytes(s){try{return unescape(encodeURIComponent(s)).length}catch(e){return 999}}
function validateSSID(id){var v=$(id).value;if(!v){alert('SSID cannot be empty');$(id).focus();return false}if(ssidBytes(v)>32){alert('SSID must not exceed 32 UTF-8 bytes. Emoji use multiple bytes.');$(id).focus();return false}return true}
function applyIt(){
 if(!validateSSID('wrtmax_ssid2')||!validateSSID('wrtmax_ssid5'))return;
 $('wrtmax_wifi_pw_enable').value=$('pw_en').checked?1:0; $('wrtmax_pppoe_nodhcp').value=$('nodhcp').checked?1:0;
 $('wrtmax_reset_lock').value=$('rl').checked?1:0; $('wrtmax_smart_rf').value=$('srf').checked?1:0;
 if($('pw_en').checked&&$('wrtmax_wifi_pw').value.length<8){alert('Wi-Fi password must be at least 8 characters');return}
 if(!/^\d+\.\d+\.\d+\.\d+$/.test($('wrtmax_lan_ip').value)){alert('Invalid IPv4 address');return}
 if(!confirm('Settings will be applied and the router will reboot. Continue?'))return;
 document.form.submit();}
</script>
</head>
<body onload="load()">
<iframe name="hidden_frame" id="hidden_frame" width="0" height="0" frameborder="0" style="display:none"></iframe>
<form method="post" name="form" action="/start_apply.htm" target="hidden_frame">
<input type="hidden" name="current_page" value="QuickSetup.asp">
<input type="hidden" name="next_page" value="QuickSetup.asp">
<input type="hidden" name="next_host" value="">
<input type="hidden" name="sid_list" value="WrtMax;">
<input type="hidden" name="group_id" value="">
<input type="hidden" name="action_mode" value=" Apply ">
<input type="hidden" name="action_script" value="reboot">
<input type="hidden" name="wrtmax_mode" id="wrtmax_mode" value="ap">
<input type="hidden" name="wrtmax_wifi_pw_enable" id="wrtmax_wifi_pw_enable">
<input type="hidden" name="wrtmax_pppoe_nodhcp" id="wrtmax_pppoe_nodhcp">
<input type="hidden" name="wrtmax_reset_lock" id="wrtmax_reset_lock">
<input type="hidden" name="wrtmax_smart_rf" id="wrtmax_smart_rf">
<div id="qs">
 <div class="card"><h2>Select Operation Mode</h2>
  <div class="modes">
   <div id="c-pppoe" class="mode m-pppoe" onclick="pickMode('pppoe')">PPPoE Dial-up<small>Router + WAN login</small></div>
   <div id="c-ap" class="mode m-ap sel" onclick="pickMode('ap')">Access Point<small>Default - MikroTik Hotspot</small></div>
   <div id="c-wds" class="mode m-wds" onclick="pickMode('wds')">WDS Bridge<small>Wireless bridge</small></div>
   <div id="c-mesh" class="mode m-mesh" onclick="pickMode('mesh')">MESH System<small>AP-Client / Repeater</small></div>
  </div></div>
 <div class="card">
  <div class="tabs"><button type="button" id="b0" onclick="tab(0)">Current Mode</button><button type="button" id="b1" onclick="tab(1)">WAN Settings</button><button type="button" id="b2" onclick="tab(2)">Wireless Settings</button><button type="button" id="b3" onclick="tab(3)">More Settings</button></div>

  <div id="t0" class="pane"><h2 id="cur"></h2>
   <div class="row only-ap"><label>IPv4 Address</label><input type="text" name="wrtmax_lan_ip" id="wrtmax_lan_ip" value="192.168.1.20"></div>
   <div class="row only-ap"><label>Netmask</label><input type="text" name="wrtmax_lan_mask" id="wrtmax_lan_mask" value="255.255.255.0"></div>
   <div class="row only-ap"><label>Add VLAN (ID, optional)</label><input type="text" name="wrtmax_vlan_id" id="wrtmax_vlan_id" placeholder="e.g. 10 (empty = none)"></div>
   <div class="row mm mm-wds"><label>WDS Mode</label><select name="wrtmax_wds_mode" id="wrtmax_wds_mode"><option value="ap">AP Only</option><option value="lazy">Lazy</option><option value="bridge">Bridge</option><option value="repeater">Repeater</option></select></div>
   <div class="row mm mm-mesh"><label>Mesh Type</label><select name="wrtmax_mesh_type" id="wrtmax_mesh_type"><option value="apcli">AP-Client</option><option value="repeater">Universal Repeater</option><option value="wdsmesh">WDS Mesh link</option></select></div>
  </div>

  <div id="t1" class="pane"><h2>WAN Settings</h2>
   <div class="row mm mm-pppoe"><label>WAN Interface</label><select><option>WAN (blue port)</option></select></div>
   <div class="row mm mm-pppoe"><label>PPPoE Username</label><input type="text" name="wrtmax_pppoe_user" id="wrtmax_pppoe_user" autocomplete="off"></div>
   <div class="row mm mm-pppoe"><label>PPPoE Password</label><input type="password" name="wrtmax_pppoe_pass" id="wrtmax_pppoe_pass" autocomplete="off"></div>
   <div class="row mm mm-pppoe"><label>Custom DNS</label><input type="text" name="wrtmax_pppoe_dns" id="wrtmax_pppoe_dns" placeholder="1.1.1.1"></div>
   <div class="row mm mm-pppoe"><label>Disable DHCP Server</label><input type="checkbox" id="nodhcp"></div>
   <div class="row mm mm-wds"><label>Remote MAC</label><input type="text" name="wrtmax_wds_mac" id="wrtmax_wds_mac" placeholder="AA:BB:CC:DD:EE:FF"></div>
   <div class="row mm mm-wds mm-mesh"><label>Remote SSID</label><input type="text" name="wrtmax_wds_ssid" id="wrtmax_wds_ssid"></div>
   <div class="row mm mm-wds mm-mesh"><label>Encryption</label><select name="wrtmax_wds_enc" id="wrtmax_wds_enc"><option value="none">None</option><option value="aes">WPA2-AES</option></select></div>
   <div class="row mm mm-wds mm-mesh"><label>Link Key</label><input type="password" name="wrtmax_wds_key" id="wrtmax_wds_key"></div>
   <p class="hint" id="apnote">Access Point mode: the blue port is the uplink to MikroTik; DHCP/DNS stay on MikroTik.</p>
  </div>

  <div id="t2" class="pane"><h2>Wireless Settings</h2>
   <div class="row"><label>SSID 2.4 GHz</label><input type="text" name="wrtmax_ssid2" id="wrtmax_ssid2" value="AbduRaheem_2G" autocomplete="off"></div>
   <div class="row"><label>SSID 5 GHz</label><input type="text" name="wrtmax_ssid5" id="wrtmax_ssid5" value="AbduRaheem_5G" autocomplete="off"></div>
   <div class="row"><label>Channel 2.4 GHz</label><select name="wrtmax_ch2" id="wrtmax_ch2"></select></div>
   <div class="row"><label>Channel 5 GHz</label><select name="wrtmax_ch5" id="wrtmax_ch5"></select></div>
   <div class="row"><label>MORE GUEST.SSID</label><select name="wrtmax_guests" id="wrtmax_guests"><option>0</option><option>1</option><option>2</option><option>3</option><option>4</option></select></div>
   <div class="row"><label>Wi-Fi Password Protection</label><label class="sw"><input type="checkbox" id="pw_en"><span></span></label><span class="hint">Unchecked = Open Wi-Fi (MikroTik Hotspot)</span></div>
   <div class="row"><label>Wi-Fi Password</label><input type="password" name="wrtmax_wifi_pw" id="wrtmax_wifi_pw" placeholder="min 8 chars" autocomplete="new-password"></div>
  </div>

  <div id="t3" class="pane"><h2>More Settings</h2>
   <div class="row"><label>Lock physical Reset button</label><label class="sw"><input type="checkbox" id="rl"><span></span></label><span class="hint">ON = reset button ignored (wrtmax_reset_lock=1)</span></div>
   <div class="row"><label>Smart idle RF optimizer</label><label class="sw"><input type="checkbox" id="srf"><span></span></label><span class="hint">Lower TX after 4h idle, re-pick channel after 6h</span></div>
   <div class="row"><label>MikroTik DHCP server MAC</label><input type="text" name="wrtmax_dhcp_server_mac" id="wrtmax_dhcp_server_mac" placeholder="optional: only this MAC may offer DHCP"></div>
  </div>
 </div>
 <div class="card" style="text-align:center"><button type="button" class="save" onclick="applyIt()">Save &amp; Apply</button></div>
</div></form>
</body></html>
