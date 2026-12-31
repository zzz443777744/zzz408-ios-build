import os, sys, shutil, zipfile, struct, subprocess, tempfile, plistlib
base, dylib, out = sys.argv[1], sys.argv[2], sys.argv[3]
work = tempfile.mkdtemp(prefix='p408inj_')
with zipfile.ZipFile(base) as z: z.extractall(work)
app = os.path.join(work, 'Payload', 'Zzz.app')
binp = os.path.join(app, 'HBuilder')
subprocess.check_call(['install_name_tool', '-id', '@executable_path/P408Bridge.dylib', dylib])
shutil.copy2(dylib, os.path.join(app, 'P408Bridge.dylib'))
# patch JS UTS calls to native P408Bridge
jsp = os.path.join(app, 'Pandora/apps/__UNI__571A37D/www/app-service.js')
s = open(jsp, 'r', encoding='utf-8', errors='ignore').read()
marker = 'const{registerUTSInterface'
shim = r'''(function(){try{var U=uni;if(!U||!U.initUTSProxyFunction||U.__p408Patched)return;var orig=U.initUTSProxyFunction;U.__p408Patched=1;function call(n,a){try{var B=plus.ios.importClass("P408Bridge");if(!B)return "";return plus.ios.invoke.apply(plus.ios,[B,n].concat(a||[]))}catch(e){return ""}}U.initUTSProxyFunction=function(){var c=arguments[1]||{},nm=c.name||"";if(nm==="startP408BgPassiveByJs")return function(mac,token,pairKey,threshold,ct,ar,locked,running,unlocked,wasNear,pending){call("startWithConfig:",[JSON.stringify({mac:mac||"",token:token||"",pairKey:pairKey||"",threshold:threshold||-75,connectTrigger:!!ct,autoRetry:ar!==false,carLock:!!locked,carRunning:!!running,unlocked:!!unlocked,wasNear:!!wasNear,pendingOffLock:!!pending})])};if(nm==="stopP408BgPassiveByJs")return function(cancel){call("stopWithCancel:",[!!cancel])};if(nm==="getP408BgStateByJs")return function(){return call("state")+""};if(nm==="isP408BgActiveByJs")return function(){return call("isActive")+""==="1"};if(nm==="getP408BgTokenByJs")return function(){return call("getToken")+""};if(nm==="setP408BgTokenByJs")return function(t){call("setToken:",[t||""])};if(nm==="startP408KeepAliveByJs"||nm==="stopP408KeepAliveByJs")return function(){};if(nm==="isP408KeepAliveRunningByJs")return function(){return call("isActive")+""==="1"};return orig.apply(U,arguments)};}catch(e){}})();'''
if marker in s and '__p408Patched' not in s:
    s = s.replace(marker, shim + marker, 1)
open(jsp, 'w', encoding='utf-8').write(s)
# inject LC_LOAD_DYLIB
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
assert load_end + cmdsize <= minoff
newcmd = struct.pack('<IIIIII', 0xC, cmdsize, 24, 2, 0x10000, 0x10000) + path + b'\0' * (cmdsize - 24 - len(path))
d[load_end:load_end + cmdsize] = newcmd
struct.pack_into('<II', d, 16, ncmds + 1, szcmds + cmdsize)
open(binp, 'wb').write(d)
subprocess.check_call(['codesign', '--force', '--deep', '--sign', '-', app])
if os.path.exists(out): os.remove(out)
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for root, dirs, files in os.walk(work):
        for fn in files:
            full = os.path.join(root, fn)
            z.write(full, os.path.relpath(full, work))
print('INJECT_OK', out, os.path.getsize(out))
