import os, sys, shutil, zipfile, struct, subprocess, tempfile, plistlib

base, dylib, appex_src, ent_dir, out = sys.argv[1:6]
work = tempfile.mkdtemp(prefix='p408inj_')
with zipfile.ZipFile(base) as z:
    z.extractall(work)
app = os.path.join(work, 'Payload', 'Zzz.app')
binp = os.path.join(app, 'HBuilder')

# 1) dylib injection
subprocess.check_call(['install_name_tool', '-id', '@executable_path/P408Bridge.dylib', dylib])
dylib_dst = os.path.join(app, 'P408Bridge.dylib')
shutil.copy2(dylib, dylib_dst)

# 2) embed WidgetKit extension
plugins = os.path.join(app, 'PlugIns')
os.makedirs(plugins, exist_ok=True)
appex_dst = os.path.join(plugins, 'ZzzWidget.appex')
if os.path.exists(appex_dst):
    shutil.rmtree(appex_dst)
shutil.copytree(appex_src, appex_dst)
# use the canonical WidgetKit Info.plist (must carry CFBundleSupportedPlatforms/UIDeviceFamily, otherwise iOS may not register the extension in the widget gallery)
src_widget_info = os.path.join(ent_dir, 'WidgetInfo.plist')
if os.path.exists(src_widget_info):
    shutil.copy2(src_widget_info, os.path.join(appex_dst, 'Info.plist'))

APP_VER, APP_BUILD = '1.0.93', '193'

# 3) app Info.plist: register zzz408 URL scheme for widget fallback taps, bump build version
plist_path = os.path.join(app, 'Info.plist')
with open(plist_path, 'rb') as f:
    info = plistlib.load(f)
info['CFBundleShortVersionString'] = APP_VER
info['CFBundleVersion'] = APP_BUILD
url_types = info.get('CFBundleURLTypes', [])
scheme_exists = any('zzz408' in (t.get('CFBundleURLSchemes') or []) for t in url_types)
if not scheme_exists:
    url_types.append({'CFBundleURLName': 'com.p408.remote.widget', 'CFBundleURLSchemes': ['zzz408']})
    info['CFBundleURLTypes'] = url_types
with open(plist_path, 'wb') as f:
    plistlib.dump(info, f)
# keep extension version in lockstep with the host app
appex_info_path = os.path.join(appex_dst, 'Info.plist')
with open(appex_info_path, 'rb') as f:
    winfo = plistlib.load(f)
winfo['CFBundleShortVersionString'] = APP_VER
winfo['CFBundleVersion'] = APP_BUILD
for k, v in [('CFBundleSupportedPlatforms', ['iPhoneOS']), ('UIDeviceFamily', [1, 2]), ('LSRequiresIPhoneOS', True), ('DTPlatformName', 'iphoneos'), ('DTPlatformVersion', '18.5'), ('DTSDKName', 'iphoneos18.5'), ('DTXcode', '1640')]:
    winfo.setdefault(k, v)
with open(appex_info_path, 'wb') as f:
    plistlib.dump(winfo, f)

# 4) patch JS UTS proxy: bridge widget APIs and URL-scheme commands
jsp = os.path.join(app, 'Pandora/apps/__UNI__571A37D/www/app-service.js')
s = open(jsp, 'r', encoding='utf-8', errors='ignore').read()
marker = 'const{registerUTSInterface'
shim = r'(function(){try{var U=uni;if(!U||!U.initUTSProxyFunction||U.__p408Patched3)return;var orig=U.initUTSProxyFunction;U.__p408Patched3=1;function call(n,a){try{var B=plus.ios.importClass("P408Bridge");if(!B)return "";return plus.ios.invoke.apply(plus.ios,[B,n].concat(a||[]))}catch(e){return ""}}U.initUTSProxyFunction=function(){var c=arguments[1]||{},nm=c.name||"";if(nm==="startP408BgPassiveByJs")return function(mac,token,pairKey,threshold,ct,ar,locked,running,unlocked,wasNear,pending,connectDelayMs){call("startWithConfig:",[JSON.stringify({mac:mac||"",token:token||"",pairKey:pairKey||"",threshold:threshold||-75,connectTrigger:!!ct,autoRetry:ar!==false,carLock:!!locked,carRunning:!!running,unlocked:!!unlocked,wasNear:!!wasNear,pendingOffLock:!!pending,connectDelayMs:Number(connectDelayMs)||0})])};if(nm==="stopP408BgPassiveByJs")return function(cancel){call("stopWithCancel:",[!!cancel])};if(nm==="getP408BgStateByJs")return function(){return call("state")+""};if(nm==="isP408BgActiveByJs")return function(){return call("isActive")+""==="1"};if(nm==="getP408BgTokenByJs")return function(){return call("getToken")+""};if(nm==="setP408BgTokenByJs")return function(t){call("setToken:",[t||""])};if(nm==="getP408BgMacByJs")return function(){return call("getPeripheralId")+""};if(nm==="clearP408BgPendingLockByJs")return function(){call("clearPendingOffLock",[])};if(nm==="appendP408BgLogByJs")return function(msg){call("appendBgLog:",[String(msg||"")])};if(nm==="getP408BgLogByJs")return function(){return call("getBgLog")+""};if(nm==="clearP408BgLogByJs")return function(){call("clearBgLog",[])};if(nm==="startP408KeepAliveByJs"||nm==="stopP408KeepAliveByJs")return function(){};if(nm==="isP408KeepAliveRunningByJs")return function(){return call("isActive")+""==="1"};if(nm==="updateP408WidgetStateByJs")return function(){var a=[].slice.call(arguments);call("updateWidgetState:",[JSON.stringify(a)])};if(nm==="updateP408WidgetCarImageByJs")return function(p){call("updateWidgetCarImage:",[p||""])};if(nm==="updateP408WidgetMqttConfigByJs")return function(){var a=[].slice.call(arguments);call("updateWidgetMqttConfig:",[JSON.stringify(a)])};if(nm==="requestP408WidgetUpdateByJs")return function(){call("requestWidgetReload",[])};return orig.apply(U,arguments);};function wurl(){try{var u=plus.runtime.arguments||"";u=String(u);if(u.indexOf("widget?")>=0&&u.indexOf("cmd=")>=0){call("handleWidgetUrl:",[u])}}catch(e){}}function hook(){try{setTimeout(wurl,800);plus.globalEvent.addEventListener("newintent",function(){setTimeout(wurl,400)})}catch(e){}}if(window.plus){setTimeout(hook,800)}else{document.addEventListener("plusready",function(){setTimeout(hook,400)})}}catch(e){}})();'
if marker in s:
    if '__p408Patched3' not in s:
        s = s.replace(marker, shim + marker, 1)
else:
    print('WARN: JS marker not found')

# 4b) enable the native CoreBluetooth background manager on iOS too.
# The compiled page code only handed off to native on Android; iOS was left on WebView JS timers,
# which iOS suspends after a few minutes (passive unlock died until the Bluetooth page reconnected).
import re as _re
if '__p408IosNativeBg' not in s:
    s2 = _re.sub(r'handoffToNativeBg\(\)\{if\(this\.bgNativeOwned\)return;let e=!1;try\{e="android"===uni\.getSystemInfoSync\(\)\.platform\}catch\([A-Za-z_$][A-Za-z0-9_$]*\)\{\}if\(!e\)return;',
                 'handoffToNativeBg(){if(this.bgNativeOwned)return;', s, count=1)
    # onHide: force the bgKeep branch to use handoffToNativeBg() (was Android-only ternary)
    s2 = _re.sub(r'let e=!1;try\{e="android"===uni\.getSystemInfoSync\(\)\.platform\}catch\(n\)\{\}e\?this\.handoffToNativeBg\(\):this\.needBleLink\(\)&&',
                 'let e=!0;e?this.handoffToNativeBg():this.needBleLink()&&', s2, count=1)
    # handleAppHide: run the handoff on iOS as well (was wrapped in isAndroid && (...))
    oldH = 'let e=!1;try{e="android"===uni.getSystemInfoSync().platform}catch(t){}e&&(this.pageVisible=!1,this.hiddenAt||(this.hiddenAt=Date.now()),this.scheduleMqttAwayDisconnect(),clearTimeout(this.idleTimer),this.idleTimer=null,this.handoffToNativeBg(),this.setBackgroundWakeLock(!0))'
    newH = 'this.pageVisible=!1,this.hiddenAt||(this.hiddenAt=Date.now()),this.scheduleMqttAwayDisconnect(),clearTimeout(this.idleTimer),this.idleTimer=null,this.handoffToNativeBg(),this.setBackgroundWakeLock(!0)'
    if oldH in s2:
        s2 = s2.replace(oldH, newH, 1)
    else:
        print('WARN: handleAppHide pattern not found')
    # onShow: clear stale reconnect flags/timers left over when iOS suspended the WebView,
    # otherwise autoReconnectBle() sees bleReconnecting==true and never retries (required Bluetooth-page tap)
    oldS = 'onShow(){this.pageVisible=!0,this.startStateAgeTimer(),'
    newS = 'onShow(){this.pageVisible=!0,this.stopReconnect(),this.startStateAgeTimer(),'
    if oldS in s2:
        s2 = s2.replace(oldS, newS, 1)
    else:
        print('WARN: onShow pattern not found')
    if 'handoffToNativeBg(){if(this.bgNativeOwned)return;let e=!1' in s2:
        print('WARN: handoffToNativeBg guard not removed')
    if 'let e=!0;e?this.handoffToNativeBg()' not in s2:
        print('WARN: onHide handoff patch not applied')
    s2 += '/*__p408IosNativeBg*/'
    s = s2
open(jsp, 'w', encoding='utf-8').write(s)

# 5) inject LC_LOAD_DYLIB
d = bytearray(open(binp, 'rb').read())
magic, cpu, sub, ft, ncmds, szcmds = struct.unpack_from('<IiiIII', d, 0)
assert magic == 0xfeedfacf, hex(magic)
load_end = 32 + szcmds
o = 32; minoff = 1 << 60
for _ in range(ncmds):
    cmd, cs = struct.unpack_from('<II', d, o)
    if cmd == 0x19:
        nsect = struct.unpack_from('<I', d, o + 64)[0]
        so = o + 72
        for j in range(nsect):
            off = struct.unpack_from('<I', d, so + j * 80 + 48)[0]
            if off > 0: minoff = min(minoff, off)
    o += cs
path = b'@executable_path/P408Bridge.dylib\0'
cmdsize = 24 + ((len(path) + 7) // 8) * 8
assert load_end + cmdsize <= minoff, 'no load-command padding'
newcmd = struct.pack('<IIIIII', 0xC, cmdsize, 24, 2, 0x10000, 0x10000) + path + b'\0' * (cmdsize - 24 - len(path))
d[load_end:load_end + cmdsize] = newcmd
struct.pack_into('<II', d, 16, ncmds + 1, szcmds + cmdsize)
open(binp, 'wb').write(d)

# 6) inside-out ad-hoc signing with App Group entitlements
app_ent = os.path.join(ent_dir, 'app.entitlements')
widget_ent = os.path.join(ent_dir, 'widget.entitlements')
fw_dir = os.path.join(app, 'Frameworks')
if os.path.isdir(fw_dir):
    for item in sorted(os.listdir(fw_dir)):
        if item.endswith('.framework'):
            subprocess.check_call(['codesign', '--force', '--deep', '--sign', '-', os.path.join(fw_dir, item)])
subprocess.check_call(['codesign', '--force', '--sign', '-', dylib_dst])
subprocess.check_call(['codesign', '--force', '--sign', '-', '--entitlements', widget_ent, appex_dst])
subprocess.check_call(['codesign', '--force', '--sign', '-', '--entitlements', app_ent, app])
subprocess.check_call(['codesign', '--verify', '--deep', '--strict', '--verbose=2', app])

if os.path.exists(out):
    os.remove(out)
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for root, dirs, files in os.walk(work):
        for fn in files:
            full = os.path.join(root, fn)
            z.write(full, os.path.relpath(full, work))
print('INJECT_OK', out, os.path.getsize(out))
