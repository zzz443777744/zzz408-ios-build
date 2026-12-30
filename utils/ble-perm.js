let granted = false;

function requestIgnoreBatteryOptimizations() {
  // #ifdef APP-PLUS
  try {
    if (typeof plus === "undefined" || !plus.os || plus.os.name !== "Android") return;
    const main = plus.android.runtimeMainActivity();
    const pkg = main.getPackageName();
    try {
      const PowerManager = plus.android.importClass("android.os.PowerManager");
      const pm = main.getSystemService("power");
      if (pm && pm.isIgnoringBatteryOptimizations && pm.isIgnoringBatteryOptimizations(pkg)) return;
    } catch (e) {}
    const Intent = plus.android.importClass("android.content.Intent");
    const Settings = plus.android.importClass("android.provider.Settings");
    const Uri = plus.android.importClass("android.net.Uri");
    const intent = new Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS);
    intent.setData(Uri.parse("package:" + pkg));
    main.startActivity(intent);
  } catch (e) {}
  // #endif
}

export function ensureBlePermissions() {
  return new Promise((resolve) => {
    if (granted) {
      resolve(true);
      return;
    }
    // #ifdef APP-PLUS
    try {
      if (typeof plus !== "undefined" && plus.os && plus.os.name === "Android") {
        const ver = parseInt(String(plus.os.version || "0"), 10) || 0;
        if (ver < 6) {
          granted = true;
          resolve(true);
          return;
        }
        const perms = ver >= 12
          ? ["android.permission.BLUETOOTH_SCAN", "android.permission.BLUETOOTH_CONNECT", "android.permission.ACCESS_FINE_LOCATION"]
          : ["android.permission.ACCESS_FINE_LOCATION", "android.permission.ACCESS_COARSE_LOCATION"];
        plus.android.requestPermissions(perms, (res) => {
          const denied = ((res && res.deniedAlways && res.deniedAlways.length) || (res && res.deniedPresent && res.deniedPresent.length)) ? true : false;
          if (!denied) granted = true;
          resolve(!denied);
        }, () => {
          resolve(false);
        });
        return;
      }
    } catch (e) {}
    // #endif
    granted = true;
    resolve(true);
  });
}

// 只有用户明确开启“后台无感保活”时才申请后台相关权限；关闭时不会主动弹权限框
export function ensureBackgroundPermissions() {
  return new Promise((resolve) => {
    // #ifdef APP-PLUS
    try {
      if (typeof plus !== "undefined" && plus.os && plus.os.name === "Android") {
        const ver = parseInt(String(plus.os.version || "0"), 10) || 0;
        const perms = [];
        if (ver >= 13) perms.push("android.permission.POST_NOTIFICATIONS");
        if (ver >= 12) {
          perms.push("android.permission.BLUETOOTH_SCAN");
          perms.push("android.permission.BLUETOOTH_CONNECT");
        } else {
          perms.push("android.permission.ACCESS_FINE_LOCATION");
          perms.push("android.permission.ACCESS_COARSE_LOCATION");
        }
        const finish = (ok) => {
          // 先 resolve，让调用方在当前前台状态下启动前台服务；随后再跳转电池优化设置，
          // 避免 startActivity 把 APP 切到后台后 Android 12+ 拒绝启动前台服务。
          resolve(ok);
          if (ok) setTimeout(requestIgnoreBatteryOptimizations, 600);
        };
        if (!perms.length) {
          finish(true);
          return;
        }
        plus.android.requestPermissions(perms, (res) => {
          const denied = ((res && res.deniedAlways && res.deniedAlways.length) || (res && res.deniedPresent && res.deniedPresent.length)) ? true : false;
          finish(!denied);
        }, () => finish(false));
        return;
      }
    } catch (e) {}
    // #endif
    resolve(true);
  });
}