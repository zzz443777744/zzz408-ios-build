<template>
  <view class="page" :style="themeVars">

    <view class="card">
      <view class="group-title">显示</view>
      <view class="row" @click="openBrandEdit">
        <view class="row-text">
          <text class="name">车辆名称</text>
          <text class="desc">{{ brandName }}</text>
        </view>
        <text class="arrow">›</text>
      </view>
      <view class="row" @click="changeCarImage">
        <view class="row-text">
          <text class="name">车辆图片</text>
          <text class="desc">更换首页车辆展示图（16:9 可裁剪）</text>
        </view>
        <text class="arrow">›</text>
      </view>
      <view class="row" @click="resetCarImage">
        <view class="row-text">
          <text class="name">恢复默认图片</text>
          <text class="desc">还原出厂车辆图</text>
        </view>
        <text class="arrow">›</text>
      </view>
    </view>

    <view class="card">
      <view class="group-title">功耗模式</view>
      <view class="power-mode-list">
        <view
          class="pm-item"
          v-for="m in powerModes"
          :key="m.id"
          :class="{ active: powerMode === m.id, disabled: isShare || powerModeSaving }"
          @click="selectPowerMode(m.id)"
        >
          <view class="pm-text">
            <text class="name">{{ m.name }}</text>
          </view>
          <view class="pm-radio" :class="{ on: powerMode === m.id }">
            <view class="pm-dot" v-if="powerMode === m.id"></view>
          </view>
        </view>
      </view>
      <view class="pm-note" v-if="isShare">仅车主可修改功耗模式</view>
    </view>

    <view class="card">
      <view class="group-title">锁车方式</view>
      <view class="row">
        <view class="row-text">
          <text class="name">锁车升窗</text>
        </view>
        <switch :checked="lockWindowOn" :disabled="isShare || lockWindowSaving" :color="accentColor" @change="onLockWindowChange" />
      </view>
      <view class="pm-note" v-if="isShare">仅车主可修改锁车方式</view>
    </view>

    <view class="card">
      <view class="group-title">操作确认</view>
      <view class="row">
        <view class="row-text">
          <text class="name">锁车</text>
          <text class="desc">点击锁车时弹出二次确认</text>
        </view>
        <switch :checked="confirmActions.lock" :color="accentColor" @change="onConfirmChange('lock', $event)" />
      </view>
      <view class="row">
        <view class="row-text">
          <text class="name">解锁</text>
          <text class="desc">点击解锁时弹出二次确认</text>
        </view>
        <switch :checked="confirmActions.unlock" :color="accentColor" @change="onConfirmChange('unlock', $event)" />
      </view>
      <view class="row">
        <view class="row-text">
          <text class="name">远程启动</text>
          <text class="desc">点击启动/熄火时弹出二次确认</text>
        </view>
        <switch :checked="confirmActions.engine" :color="accentColor" @change="onConfirmChange('engine', $event)" />
      </view>
      </view>

    <view class="card">
      <view class="group-title">蓝牙</view>
      <view class="row">
        <view class="row-text">
          <text class="name">蓝牙控车</text>
        </view>
        <switch :checked="bleCtrlOn" :color="accentColor" @change="onBleCtrlChange" />
      </view>
      <view class="row">
        <view class="row-text">
          <text class="name">无感入车</text>
        </view>
        <switch :checked="passiveEntryOn" :color="accentColor" @change="onPassiveChange" />
      </view>
      <view class="row">
        <view class="row-text">
          <text class="name">后台无感保活</text>
        </view>
        <switch :checked="passiveBackgroundOn" :color="accentColor" @change="onBackgroundKeepChange" />
      </view>
      <view class="row" @click="copyBgLog">
        <view class="row-text">
          <text class="name">后台无感日志</text>
          <text class="desc">复制原生后台扫描/连接/认证记录，排障用</text>
        </view>
        <text class="arrow">›</text>
      </view>
      <view class="row" @click="clearBgLog">
        <view class="row-text">
          <text class="name">清空后台无感日志</text>
          <text class="desc">测试前清空，避免混入上一版旧日志</text>
        </view>
        <text class="arrow">›</text>
      </view>
      <view class="row">
        <view class="row-text">
          <text class="name">失败自动重试</text>
        </view>
        <switch :checked="passiveAutoRetry" :color="accentColor" @change="onAutoRetryChange" />
      </view>
      <view class="row" @click="openCalibMenu">
        <view class="row-text">
          <text class="name">距离标定</text>
        </view>
        <text class="arrow">›</text>
      </view>
    </view>

    <view class="card">
      <view class="group-title">共享</view>
      <view class="row" @click="openShareMenu">
        <view class="row-text">
          <text class="name">共享给他人使用</text>
          <text class="desc">{{ shareDisabled ? (shareHint || '当前不可共享') : (shareOn ? '点击查看共享二维码' : '生成共享绑定码，最多共享 1 人') }}</text>
        </view>
        <view @click.stop><switch :checked="shareOn" :color="accentColor" :disabled="shareDisabled" @change="onShareChange" /></view>
      </view>
    </view>

    <view class="card">
      <view class="group-title">系统</view>
      <view class="row" @click="goBindPage">
        <view class="row-text">
          <text class="name">连接信息</text>
          <text class="desc">接入参数</text>
        </view>
        <text class="arrow">›</text>
      </view>
      <view class="row" @click="unbindDevice">
        <view class="row-text">
          <text class="name">解除绑定</text>
          <text class="desc">清除本机绑定，需重新扫码才能使用</text>
        </view>
        <text class="arrow">›</text>
      </view>
      <view class="row" v-if="!isShare" @click="resetModule">
        <view class="row-text">
          <text class="name">模块重启</text>
          <text class="desc">仅重启车载模块，不检查固件更新（约30秒恢复）</text>
        </view>
        <text class="arrow">›</text>
      </view>
    </view>

    <view class="card">
      <view class="group-title">关于</view>
      <view class="row version-row">
        <text class="name">APP版本号</text>
        <text class="version-val">{{ appVersion }}</text>
      </view>
      <view class="row version-row">
        <text class="name">固件版本号</text>
        <text class="version-val">{{ fwVersion || "--" }}</text>
      </view>
      <view class="row" @click="checkUpdate">
        <view class="row-text">
          <text class="name">固件更新</text>
          <text class="desc">重启模块并联网检查固件更新（点击才检查）</text>
        </view>
        <text class="arrow">›</text>
      </view>
      <view class="row" @click="checkAppUpdate">
        <view class="row-text">
          <text class="name">APP更新</text>
          <text class="desc">检查 APP 新版本</text>
        </view>
        <text class="arrow">›</text>
      </view>
    </view>

    <view class="cal-mask" v-if="calibVisible" @click="calibVisible = false">
      <view class="cal-dlg" @click.stop>
        <view class="cal-head">
          <view class="cal-title-row">
            <view class="cal-badge"><text class="cal-ico">◎</text></view>
            <text class="cal-title">距离标定</text>
          </view>
          <view class="cal-close" @click="calibVisible = false"><text class="cal-close-t">✕</text></view>
        </view>
        <view class="cal-toggle-row">
          <text class="cal-toggle-name">连接就触发</text>
          <switch :checked="passiveConnectTrigger" :color="accentColor" @change="onConnectTriggerChange" />
        </view>
        <view class="cal-body">
          <view class="cal-now">
            <text class="cal-now-label">当前信号</text>
            <view class="cal-now-val-row">
              <text class="cal-now-val">{{ calCurrentVal }}</text>
              <text class="cal-now-unit" v-if="calCurrentVal !== '--'">dBm</text>
            </view>
          </view>
          <view class="cal-info">
            <view class="cal-info-row">
              <text class="cal-info-lb">默认信号</text>
              <text class="cal-info-val">-65 dBm</text>
            </view>
            <view class="cal-info-row">
              <text class="cal-info-lb">标定信号</text>
              <text class="cal-info-val accent">{{ unlockRssi }} dBm</text>
            </view>
          </view>
        </view>
        <view class="cal-actions">
          <view class="cal-btn primary" :class="{ disabled: passiveConnectTrigger }" @click="onCalibrate"><text class="cal-btn-t">用当前位置标定</text></view>
          <view class="cal-btn" :class="{ disabled: passiveConnectTrigger }" @click="resetCalibrate"><text class="cal-btn-t">恢复默认</text></view>
        </view>
      </view>
    </view>

    <view class="cal-mask" v-if="shareVisible" @click="shareVisible = false">
      <view class="cal-dlg share-dlg" @click.stop>
        <view class="cal-head">
          <view class="cal-title-row">
            <view class="cal-badge"><text class="cal-ico">◎</text></view>
            <text class="cal-title">共享给他人使用</text>
          </view>
          <view class="cal-close" @click="shareVisible = false"><text class="cal-close-t">✕</text></view>
        </view>
        <view class="share-modal-body">
          <canvas canvas-id="shareQr" id="shareQr" class="share-qr" :style="{ width: qrSize + 'px', height: qrSize + 'px' }"></canvas>
          <text class="share-warn">最多共享 1 人 · 请勿转发给第二个人</text>
          <text class="share-code">{{ shareCode }}</text>
          <view class="share-btn" @click="copyShareCode"><text class="share-btn-t">复制共享码</text></view>
          <text class="share-note">对方安装 APP 后在「连接信息」页扫码或粘贴此共享码即可绑定。关闭开关会立即清除对方的车端共享绑定与权限（对方在线马上解绑，离线则下次打开自动解绑；车辆离线时会在恢复在线/下次打开首页后自动补发清除）。</text>
        </view>
      </view>
    </view>

    <view class="brand-mask" v-if="brandEditing" @click="brandEditing = false">
      <view class="brand-dlg" @click.stop>
        <text class="brand-title">车辆名称</text>
        <input class="brand-input" v-model="brandInput" maxlength="14" placeholder="标致 408" placeholder-class="brand-ph" />
        <view class="brand-btns">
          <view class="brand-btn" @click="brandEditing = false"><text class="brand-btn-t">取消</text></view>
          <view class="brand-btn ok" @click="saveBrand"><text class="brand-btn-t">保存</text></view>
        </view>
      </view>
    </view>
  </view>
</template>

<script>

import { sendCmdTemp, publishCmdAck, mqttDisconnect, clearBindingStorage, genOwnerToken } from "@/utils/cloud.js";
import { startP408KeepAlive, stopP408KeepAlive, stopP408BgPassive, getP408BgLog, clearP408BgLog, updateP408WidgetState, updateP408WidgetCarImage, updateP408WidgetMqttConfig } from "@/uni_modules/p408-keepalive";
import { ensureBackgroundPermissions } from "@/utils/ble-perm.js";
import qrcode from "@/utils/qrcode.js";

import { themeStyle, themeAccent, applyNavTheme } from "@/utils/theme.js";

// 远程升级清单地址（releases.json，见交付包 04_OTA升级网站）。
// 打包前把这行改成实际托管地址即可让「APP 更新」自动检查；
// 运行期也可用 uni.setStorageSync("appUpdateManifestUrl", url) 覆盖。
const DEFAULT_APP_UPDATE_MANIFEST_URL = "";

export default {
  data() {
    return {
      themeVars: themeStyle("obsidian"),
      accentColor: themeAccent("obsidian"),
      appVersion: "",
      fwVersion: "",

      confirmActions: { lock: false, unlock: false, engine: false, ble: false },
      passiveEntryOn: false,
      bleCtrlOn: false,
      passiveAutoRetry: true,
      passiveConnectTrigger: false,
      passiveBackgroundOn: false,
      unlockRssi: -65,
      powerMode: "normal",
      powerModeSaving: false,
      lockWindowOn: true,
      lockWindowSaving: false,
      isShare: false,
      powerModes: [
        {
          id: "normal",
          name: "正常模式"
        },
        {
          id: "low",
          name: "低功耗模式"
        }
      ],
      calibVisible: false,
      bleLastRssi: null,
      bleLastRssiTs: 0,
      rssiWatchTimer: null,
      rssiTick: 0,

      brandName: "标致 408",
      brandEditing: false,
      brandInput: "",

      shareOn: false,
      shareDisabled: false,
      shareHint: "",
      shareCode: "",
      shareVisible: false,
      qrSize: 210
    };
  },
  computed: {
    bleRssiText() {
      void this.rssiTick;
      if (this.bleLastRssi == null || !this.bleLastRssiTs || Date.now() - this.bleLastRssiTs > 6000) return "未连接/--";
      return this.bleLastRssi + " dBm";
    },
    calCurrentVal() {
      void this.rssiTick;
      if (this.bleLastRssi == null || !this.bleLastRssiTs || Date.now() - this.bleLastRssiTs > 6000) return "--";
      return this.bleLastRssi;
    }
  },
  onShow() {

    const themeId = uni.getStorageSync("appTheme") || "obsidian";
    this.themeVars = themeStyle(themeId);
    this.accentColor = themeAccent(themeId);
    applyNavTheme(themeId);
    const saved = uni.getStorageSync("confirmActions") || {};
    this.confirmActions = {
      lock: !!saved.lock,
      unlock: !!saved.unlock,
      engine: !!saved.engine,
      ble: !!saved.ble
    };
    this.brandName = uni.getStorageSync("brandName") || "标致 408";
    const cd = uni.getStorageSync("currentDev") || {};
    this.isShare = !!cd.isShare;
    const pmDev = uni.getStorageSync("powerModeDev") || "";
    const storedPm = uni.getStorageSync("powerMode") || "";
    this.powerMode = (pmDev === (cd.dev || "") && /^(normal|low)$/.test(storedPm)) ? storedPm : "normal";
    uni.$off("powerModeSync", this.onPowerModeSync);
    uni.$on("powerModeSync", this.onPowerModeSync);
    const lwDev = uni.getStorageSync("lockWindowDev") || "";
    const storedLw = uni.getStorageSync("lockWindow");
    this.lockWindowOn = !(lwDev === (cd.dev || "") && (storedLw === false || storedLw === "false" || storedLw === 0 || storedLw === "0"));
    uni.$off("lockWindowSync", this.onLockWindowSync);
    uni.$on("lockWindowSync", this.onLockWindowSync);
    const peDev = uni.getStorageSync("passiveEntryDev") || "";
    this.passiveEntryOn = !!uni.getStorageSync("passiveEntryOn") && (!peDev || peDev === (cd.dev || ""));
    this.bleCtrlOn = !!uni.getStorageSync("bleCtrlOn");
    const ur = uni.getStorageSync("passiveUnlockRssi");
    this.unlockRssi = (ur !== "" && ur !== null && ur !== undefined && isFinite(Number(ur)))
      ? Math.max(-95, Math.min(-35, Math.round(Number(ur)))) : -65;
    const ar = uni.getStorageSync("passiveAutoRetry");
    this.passiveAutoRetry = (ar === "" || ar === null || ar === undefined) ? true : !!ar;
    this.passiveConnectTrigger = !!uni.getStorageSync("passiveConnectTrigger");
    this.passiveBackgroundOn = !!uni.getStorageSync("passiveBackgroundOn");
    this.loadAppVersion();
    this.loadFirmwareVersion();
    this.initShare();
    this.startRssiWatch();
  },
  onHide() {
    this.stopRssiWatch();
    uni.$off("powerModeSync", this.onPowerModeSync);
    uni.$off("lockWindowSync", this.onLockWindowSync);
  },
  onUnload() {
    this.stopRssiWatch();
    uni.$off("powerModeSync", this.onPowerModeSync);
    uni.$off("lockWindowSync", this.onLockWindowSync);
  },
  methods: {
    loadAppVersion() {
      let v = "";
      // #ifdef APP-PLUS
      try { v = plus.runtime.version || ""; } catch (e) {}
      // #endif
      if (!v) {
        try {
          const info = typeof uni.getAppBaseInfo === "function" ? uni.getAppBaseInfo() : uni.getSystemInfoSync();
          v = (info && info.appVersion) || "";
        } catch (e) {}
      }
      this.appVersion = v || "1.0.89";
    },
    loadFirmwareVersion() {
      const cd = uni.getStorageSync("currentDev") || {};
      const dev = cd.dev || "";
      const fvDev = uni.getStorageSync("fwVersionDev") || "";
      const fv = uni.getStorageSync("fwVersion") || "";
      this.fwVersion = dev && fvDev === dev && fv ? String(fv) : "";
    },
    startRssiWatch() {
      this.stopRssiWatch();
      const read = () => {
        this.bleLastRssi = uni.getStorageSync("bleLastRssi");
        this.bleLastRssiTs = Number(uni.getStorageSync("bleLastRssiTs")) || 0;
        this.rssiTick++;
      };
      read();
      this.rssiWatchTimer = setInterval(read, 500);
    },
    stopRssiWatch() {
      if (this.rssiWatchTimer) {
        clearInterval(this.rssiWatchTimer);
        this.rssiWatchTimer = null;
      }
    },
    openCalibMenu() {
      this.calibVisible = true;
    },
    onCalibrate() {
      if (this.passiveConnectTrigger) {
        return uni.showToast({ title: "已开启连接就触发，请先关闭后再标定", icon: "none" });
      }
      const rssi = this.bleLastRssi;
      const ts = Number(uni.getStorageSync("bleLastRssiTs")) || 0;
      if (rssi == null || rssi === "" || !ts || Date.now() - ts > 6000) {
        return uni.showToast({ title: "蓝牙未连接，请先回首页连上车载蓝牙", icon: "none" });
      }
      this.unlockRssi = Math.max(-95, Math.min(-35, Math.round(Number(rssi))));
      uni.setStorageSync("passiveUnlockRssi", this.unlockRssi);
      this.calibVisible = false;
      uni.showToast({ title: "已标定：" + this.unlockRssi + " dBm", icon: "none" });
    },
    resetCalibrate() {
      if (this.passiveConnectTrigger) {
        return uni.showToast({ title: "已开启连接就触发，请先关闭后再标定", icon: "none" });
      }
      this.unlockRssi = -65;
      uni.setStorageSync("passiveUnlockRssi", -65);
      this.calibVisible = false;
      uni.showToast({ title: "已恢复默认 -65 dBm", icon: "none" });
    },
    onAutoRetryChange(e) {
      const on = !!(e.detail && e.detail.value);
      this.passiveAutoRetry = on;
      uni.setStorageSync("passiveAutoRetry", on);
      uni.showToast({ title: on ? "无感入车失败将自动重试" : "已关闭自动重试", icon: "none" });
    },
    onConnectTriggerChange(e) {
      const on = !!(e.detail && e.detail.value);
      this.passiveConnectTrigger = on;
      uni.setStorageSync("passiveConnectTrigger", on);
      if (on && !this.passiveEntryOn) {
        uni.showToast({ title: "已开启连接就触发，请同时打开无感入车", icon: "none" });
      } else {
        uni.showToast({ title: on ? "连接车辆蓝牙后自动解锁" : "已关闭连接就触发，使用距离标定", icon: "none" });
      }
    },
    copyBgLog() {
      // #ifdef APP-PLUS
      try {
        const raw = getP408BgLog() || "";
        if (!raw) {
          uni.showToast({ title: "暂无后台无感日志", icon: "none" });
          return;
        }
        const now = new Date();
        const head = "APP版本: " + (this.appVersion || "") + " 复制时间: " + now.getFullYear() + "-" + (now.getMonth() + 1) + "-" + now.getDate() + " " + now.getHours() + ":" + now.getMinutes() + ":" + now.getSeconds() + "\n";
        uni.setClipboardData({
          data: head + raw,
          success: () => uni.showToast({ title: "后台日志已复制", icon: "none" })
        });
      } catch (e) {
        uni.showToast({ title: "读取日志失败", icon: "none" });
      }
      // #endif
    },
    clearBgLog() {
      // #ifdef APP-PLUS
      try {
        clearP408BgLog();
        uni.showToast({ title: "后台日志已清空", icon: "none" });
      } catch (e) {
        uni.showToast({ title: "清空日志失败", icon: "none" });
      }
      // #endif
    },
    onBackgroundKeepChange(e) {
      const on = !!(e.detail && e.detail.value);
      if (!on) {
        this.passiveBackgroundOn = false;
        uni.setStorageSync("passiveBackgroundOn", false);
        // #ifdef APP-PLUS
        try {
          if (uni.getSystemInfoSync().platform === "android") {
            stopP408BgPassive(true);
            stopP408KeepAlive();
          }
        } catch (err) {
          console.warn("[BG] stop keepalive failed", err);
        }
        // #endif
        uni.showToast({ title: "已关闭后台保活", icon: "none" });
        return;
      }
      // 勾选后台保活时才申请通知/蓝牙后台/电池优化权限；取消勾选不会弹任何权限
      ensureBackgroundPermissions().then((ok) => {
        if (!ok) {
          this.passiveBackgroundOn = false;
          uni.setStorageSync("passiveBackgroundOn", false);
          uni.showToast({ title: "后台保活权限未授权，未开启", icon: "none" });
          return;
        }
        let bgStarted = true;
        // #ifdef APP-PLUS
        try {
          if (uni.getSystemInfoSync().platform === "android") {
            bgStarted = !!startP408KeepAlive();
          }
        } catch (err) {
          bgStarted = false;
          console.warn("[BG] settings keepalive toggle failed", err);
        }
        // #endif
        if (!bgStarted) {
          this.passiveBackgroundOn = false;
          uni.setStorageSync("passiveBackgroundOn", false);
          uni.showToast({ title: "后台保活服务启动失败，请回首页重试", icon: "none" });
          return;
        }
        this.passiveBackgroundOn = true;
        uni.setStorageSync("passiveBackgroundOn", true);
        if (!this.passiveEntryOn) {
          uni.showToast({ title: "已开启后台保活，请同时打开无感入车", icon: "none" });
        } else {
          uni.showToast({ title: "已开启后台原生无感，切后台生效", icon: "none" });
        }
      });
    },

    getShareState() {
      const d = uni.getStorageSync("currentDev");
      if (!d || !d.host || !d.dev) return { can: false, hint: "未绑定设备" };
      if (d.isShare) return { can: false, hint: "当前为共享绑定，不能再共享" };
      if (!d.shareUser || !d.sharePass) return { can: false, hint: "请重新扫码绑定主绑定码（新码含共享授权）" };
      return { can: true, d };
    },
    initShare() {
      const st = this.getShareState();
      this.shareDisabled = !st.can;
      this.shareHint = st.hint || "";
      if (!st.can) {
        this.shareOn = false;
        this.shareCode = "";
        this.shareVisible = false;
        return;
      }
      const on = !!uni.getStorageSync("shareOn") && uni.getStorageSync("shareOnDev") === st.d.dev;
      this.shareOn = on;
      if (on) this.buildShare(st.d);
    },
    openShareMenu() {
      if (this.shareDisabled) {
        return uni.showToast({ title: this.shareHint || "当前不可共享", icon: "none" });
      }
      if (!this.shareOn || !this.shareCode) {
        return uni.showToast({ title: "请先打开共享给他人使用", icon: "none" });
      }
      this.shareVisible = true;
      this.qrSize = Math.floor(uni.upx2px(420));
      this.$nextTick(() => {
        setTimeout(() => this.drawShareQr(), 80);
      });
    },
    buildShare(d) {
      this.shareCode = JSON.stringify({
        v: 2, h: d.host, p: d.port || 8084,
        d: d.dev, a: d.shareUser, k: d.sharePass, b: d.bleKey || ""
      });
      this.qrSize = Math.floor(uni.upx2px(420));
      if (this.shareVisible) {
        this.$nextTick(() => {
          setTimeout(() => this.drawShareQr(), 80);
        });
      }
    },
    onShareChange(e) {
      const on = !!(e.detail && e.detail.value);
      if (!on) {
        this.shareOn = false;
        this.shareCode = "";
        this.shareVisible = false;
        uni.setStorageSync("shareOn", false);
        uni.removeStorageSync("shareOnDev");
        this.revokeShareNow();
        return;
      }
      const st = this.getShareState();
      if (!st.can) {
        this.shareOn = false;
        return uni.showToast({ title: st.hint, icon: "none" });
      }
      this.shareOn = true;
      uni.setStorageSync("shareOn", true);
      uni.setStorageSync("shareOnDev", st.d.dev);

      if (st.d.shareRevokePending) {
        st.d.shareRevokePending = false;
        this.clearShareRevokeFlag(st.d.host, st.d.dev);
      }
      this.shareVisible = true;
      this.buildShare(st.d);
    },
    clearShareRevokeFlag(host, dev) {
      const cd = uni.getStorageSync("currentDev") || {};
      if (cd.dev === dev && cd.host === host && cd.shareRevokePending) {
        cd.shareRevokePending = false;
        uni.setStorageSync("currentDev", cd);
      }
      const devices = uni.getStorageSync("devices") || [];
      if (Array.isArray(devices)) {
        const i = devices.findIndex(x => x && x.host === host && x.dev === dev);
        if (i >= 0) {
          devices[i] = { ...devices[i], shareRevokePending: false };
          uni.setStorageSync("devices", devices);
        }
      }
    },

    revokeShareNow() {
      const d0 = uni.getStorageSync("currentDev") || {};
      if (!d0.dev || d0.isShare) return;
      d0.shareRevokePending = true;
      uni.setStorageSync("currentDev", d0);
      uni.showLoading({ title: "正在关闭共享…", mask: true });
      sendCmdTemp(
        Object.assign({}, d0, { claimPending: false }),
        { owner_claim: true, role: "share", owner: genOwnerToken() }
      ).then((r) => {
        uni.hideLoading();
        if (r && r.ok && r.code === 200) {
          this.clearShareRevokeFlag(d0.host, d0.dev);
          uni.showToast({ title: "已关闭共享，对方已解除绑定", icon: "none", duration: 2200 });
        } else {
          uni.showToast({ title: "已关闭；车辆上线后将自动解除共享", icon: "none", duration: 2200 });
        }
      }).catch(() => {
        uni.hideLoading();
        uni.showToast({ title: "已关闭；稍后返回首页自动解除共享", icon: "none", duration: 2200 });
      });
    },
    drawShareQr() {
      if (!this.shareCode) return;
      try {
        const qr = qrcode(0, "M");
        qr.addData(this.shareCode);
        qr.make();
        const n = qr.getModuleCount();
        const size = this.qrSize;
        const margin = 2;
        const cell = size / (n + margin * 2);
        const ctx = uni.createCanvasContext("shareQr", this);
        ctx.setFillStyle("#ffffff");
        ctx.fillRect(0, 0, size, size);
        ctx.setFillStyle("#000000");
        for (let r = 0; r < n; r++) {
          for (let c = 0; c < n; c++) {
            if (qr.isDark(r, c)) {
              ctx.fillRect((c + margin) * cell, (r + margin) * cell, Math.ceil(cell), Math.ceil(cell));
            }
          }
        }
        ctx.draw();
      } catch (err) {
        console.warn("[share] qr draw fail", err);
      }
    },
    copyShareCode() {
      if (!this.shareCode) return;
      uni.setClipboardData({
        data: this.shareCode,
        success: () => uni.showToast({ title: "共享码已复制", icon: "none" }),
        fail: () => uni.showToast({ title: "复制失败", icon: "none" })
      });
    },

    openBrandEdit() {
      this.brandInput = this.brandName;
      this.brandEditing = true;
    },
    saveBrand() {
      const v = String(this.brandInput || "").trim();
      if (!v) {
        return uni.showToast({ title: "名称不能为空", icon: "none" });
      }
      this.brandName = v;
      uni.setStorageSync("brandName", v);
      this.brandEditing = false;
      uni.showToast({ title: "已保存", icon: "none" });
    },

    onPowerModeSync(pm) {
      if (this.powerModeSaving) return;
      if (pm !== "normal" && pm !== "low") return;
      this.powerMode = pm;
    },
    sendPowerModeCommand(params, id) {
      const payload = { power_mode: id };
      const fallback = () => sendCmdTemp(params, payload).then((r) => {
        if (!r || !r.authOk) return { ok: false, reason: "账号校验失败" };
        if (!r.online) return { ok: false, reason: "车辆离线，设置未同步" };
        if (r.code === 200) return { ok: true };
        if (r.code === 400) return { ok: false, reason: "当前账号不能修改或参数无效" };
        if (r.code === 403) return { ok: false, reason: "绑定已失效，请重新扫码" };
        return { ok: false, reason: "设备未确认，请重试（可能离线或正在重连）" };
      });
      return publishCmdAck(params, payload, 6000).then((r) => {
        if (r && r.offline) return fallback();
        if (r && r.ok) return { ok: true };
        if (r && r.timeout) return { ok: false, reason: "设备未确认，请重试（可能离线或正在重连）" };
        if (r && r.code === 400) return { ok: false, reason: "当前账号不能修改或参数无效" };
        if (r && r.code === 403) return { ok: false, reason: "绑定已失效，请重新扫码" };
        return { ok: false, reason: (r && r.reason) || "设置失败，请重试" };
      }).catch(() => fallback());
    },
    selectPowerMode(id) {
      if (this.powerModeSaving) return;
      if (!id || id === this.powerMode) return;
      if (this.isShare) return uni.showToast({ title: "仅车主可修改功耗模式", icon: "none" });
      const params = uni.getStorageSync("currentDev");
      if (!params || !params.host || !params.dev || !params.appUser || !params.ownerToken) {
        return uni.showToast({ title: "未绑定设备", icon: "none" });
      }
      if (params.claimPending) return uni.showToast({ title: "绑定校验中，请稍后", icon: "none" });
      const prev = this.powerMode;
      const mode = this.powerModes.find((m) => m.id === id);
      this.powerModeSaving = true;
      uni.showLoading({ title: "正在切换…", mask: true });
      this.sendPowerModeCommand(params, id).then((r) => {
        uni.hideLoading();
        this.powerModeSaving = false;
        if (!r || !r.ok) {
          this.powerMode = prev;
          return uni.showToast({ title: (r && r.reason) || "设置失败，请重试", icon: "none" });
        }
        this.powerMode = id;
        uni.setStorageSync("powerMode", id);
        uni.setStorageSync("powerModeDev", params.dev || "");
        uni.showToast({ title: "已切换：" + (mode ? mode.name : id), icon: "none" });
      }).catch(() => {
        uni.hideLoading();
        this.powerModeSaving = false;
        this.powerMode = prev;
        uni.showToast({ title: "连接失败，设置未同步", icon: "none" });
      });
    },
    onLockWindowSync(on) {
      if (this.lockWindowSaving) return;
      this.lockWindowOn = !!on;
    },
    sendLockWindowCommand(params, on) {
      const payload = { lock_window: !!on };
      const fallback = () => sendCmdTemp(params, payload).then((r) => {
        if (!r || !r.authOk) return { ok: false, reason: "账号校验失败" };
        if (!r.online) return { ok: false, reason: "车辆离线，设置未同步" };
        if (r.code === 200) return { ok: true };
        if (r.code === 400) return { ok: false, reason: "当前账号不能修改或参数无效" };
        if (r.code === 403) return { ok: false, reason: "绑定已失效，请重新扫码" };
        return { ok: false, reason: "设备未确认，请重试（可能离线或正在重连）" };
      });
      return publishCmdAck(params, payload, 6000).then((r) => {
        if (r && r.offline) return fallback();
        if (r && r.ok) return { ok: true };
        if (r && r.timeout) return { ok: false, reason: "设备未确认，请重试（可能离线或正在重连）" };
        if (r && r.code === 400) return { ok: false, reason: "当前账号不能修改或参数无效" };
        if (r && r.code === 403) return { ok: false, reason: "绑定已失效，请重新扫码" };
        return { ok: false, reason: (r && r.reason) || "设置失败，请重试" };
      }).catch(() => fallback());
    },
    onLockWindowChange(e) {
      if (this.lockWindowSaving) return;
      const on = !!(e && e.detail && e.detail.value);
      if (this.isShare) {
        this.lockWindowOn = !on;
        return uni.showToast({ title: "仅车主可修改锁车方式", icon: "none" });
      }
      const params = uni.getStorageSync("currentDev");
      if (!params || !params.host || !params.dev || !params.appUser || !params.ownerToken) {
        this.lockWindowOn = !on;
        return uni.showToast({ title: "未绑定设备", icon: "none" });
      }
      if (params.claimPending) {
        this.lockWindowOn = !on;
        return uni.showToast({ title: "绑定校验中，请稍后", icon: "none" });
      }
      const prev = this.lockWindowOn;
      this.lockWindowSaving = true;
      uni.showLoading({ title: "正在设置…", mask: true });
      this.sendLockWindowCommand(params, on).then((r) => {
        uni.hideLoading();
        this.lockWindowSaving = false;
        if (!r || !r.ok) {
          this.lockWindowOn = prev;
          return uni.showToast({ title: (r && r.reason) || "设置失败，请重试", icon: "none" });
        }
        this.lockWindowOn = on;
        uni.setStorageSync("lockWindow", on);
        uni.setStorageSync("lockWindowDev", params.dev || "");
        uni.showToast({ title: on ? "已开启：锁车升窗" : "已关闭：仅锁车不升窗", icon: "none" });
      }).catch(() => {
        uni.hideLoading();
        this.lockWindowSaving = false;
        this.lockWindowOn = prev;
        uni.showToast({ title: "连接失败，设置未同步", icon: "none" });
      });
    },
    onConfirmChange(key, e) {
      this.confirmActions[key] = !!(e.detail && e.detail.value);
      uni.setStorageSync("confirmActions", { ...this.confirmActions });
    },

    onBleCtrlChange(e) {
      const on = !!(e.detail && e.detail.value);
      this.bleCtrlOn = on;
      uni.setStorageSync("bleCtrlOn", on);
      uni.showToast({ title: on ? "蓝牙控车已开启（无4G信号时兜底）" : "蓝牙控车已关闭，仍用4G", icon: "none" });
    },

    onPassiveChange(e) {
      const on = !!(e.detail && e.detail.value);
      const prev = this.passiveEntryOn;
      this.passiveEntryOn = on;
      const params = uni.getStorageSync("currentDev");
      if (!params || !params.host || !params.dev || !params.appUser || !params.ownerToken) {
        this.passiveEntryOn = false;
        return uni.showToast({ title: "未绑定设备", icon: "none" });
      }
      if (params.claimPending) {
        this.passiveEntryOn = false;
        return uni.showToast({ title: "绑定校验中，请稍后", icon: "none" });
      }
      const applyLocalPassive = () => {
        this.passiveEntryOn = on;
        uni.setStorageSync("passiveEntryOn", on);
        // #ifdef APP-PLUS
        try {
          if (uni.getSystemInfoSync().platform === "android") {
            if (on && this.passiveBackgroundOn) {
              startP408KeepAlive();
            } else if (!on) {
              stopP408BgPassive(true);
              stopP408KeepAlive();
            }
          }
        } catch (e) {
          console.warn("[BG] passive entry keepalive toggle failed", e);
        }
        // #endif
        if (on) {
          uni.setStorageSync("passiveEntryDev", params.dev);
          uni.showToast({ title: "无感入车已开启", icon: "none" });
        } else {
          uni.showToast({ title: "无感入车已关闭", icon: "none" });
        }
      };
      // 共享用户的“无感入车”只控制本机，不写入车端全局开关，避免把车主的无感/待锁状态改掉
      if (params.isShare) {
        applyLocalPassive();
        return;
      }
      uni.showLoading({ title: on ? "正在开启…" : "正在关闭…", mask: true });
      sendCmdTemp(params, { passive_entry: on }).then((r) => {
        uni.hideLoading();
        if (!r || !r.authOk) { this.passiveEntryOn = prev; return uni.showToast({ title: "账号校验失败", icon: "none" }); }
        if (!r.online) { this.passiveEntryOn = prev; return uni.showToast({ title: "设备离线，设置未同步", icon: "none" }); }
        if (!r.ok || r.code !== 200) { this.passiveEntryOn = prev; return uni.showToast({ title: r.code === 403 ? "绑定已失效，请重新扫码" : "设备未确认，设置未同步", icon: "none" }); }
        applyLocalPassive();
      }).catch(() => {
        uni.hideLoading();
        this.passiveEntryOn = prev;
        uni.showToast({ title: "连接失败，设置未同步", icon: "none" });
      });
    },
    goBindPage() {
      uni.navigateTo({ url: "/pages/device-bind/device-bind" });
    },

    unbindDevice() {
      const d = uni.getStorageSync("currentDev");
      if (!d || !d.dev) return uni.showToast({ title: "当前未绑定设备", icon: "none" });
      uni.showModal({
        title: "解除绑定",
        content: d.isShare
          ? "确认解除共享绑定？解除后本机将无法控制该车辆，需重新扫共享码绑定。"
          : "确认解除绑定？解除后本机将无法控制该车辆，需重新扫码绑定。",
        success: (res) => {
          if (!res.confirm) return;
          try { mqttDisconnect(); } catch (e) {}
          try { stopP408BgPassive(true); } catch (e) {}
          try { stopP408KeepAlive(); } catch (e) {}
          clearBindingStorage();
          try { updateP408WidgetMqttConfig("", 0, "", "", "", "", false); } catch (e) {}
          try { updateP408WidgetState("标致 408", false, false, 0, -1, -1, false, false, "--", 0, 0); } catch (e) {}
          try { updateP408WidgetCarImage(""); } catch (e) {}
          uni.showToast({ title: "已解除绑定", icon: "success" });
          setTimeout(() => uni.navigateBack(), 600);
        }
      });
    },

    changeCarImage() {
      uni.chooseImage({
        count: 1,
        sizeType: ["compressed"],

        crop: { quality: 90, width: 750, height: 660, resize: true },
        success: (res) => {
          const tempPath = res.tempFilePaths && res.tempFilePaths[0];
          if (!tempPath) return;
          const save = (path, note) => {
            uni.setStorageSync("carImagePath", path);
            try {
              let wpath = path;
              if (wpath && typeof plus !== "undefined" && plus.io && plus.io.convertLocalFileSystemURL) {
                wpath = plus.io.convertLocalFileSystemURL(wpath) || wpath;
              }
              updateP408WidgetCarImage(wpath);
            } catch (e) {}
            uni.showToast({ title: note || "已更换车辆图片", icon: "success" });
          };
          if (uni.saveFile) {
            uni.saveFile({
              tempFilePath: tempPath,
              success: (s) => save(s.savedFilePath),
              fail: () => save(tempPath, "已更换（临时）")
            });
          } else {
            save(tempPath);
          }
        }
      });
    },

    resetCarImage() {
      uni.showModal({
        title: "提示",
        content: "确认恢复默认车辆图片？",
        success: (res) => {
          if (res.confirm) {
            uni.removeStorageSync("carImagePath");
            try { updateP408WidgetCarImage(""); } catch (e) {}
            uni.showToast({ title: "已恢复默认" });
          }
        }
      });
    },

    checkUpdate() {
      if (this.isShare) return uni.showToast({ title: "仅车主可更新固件", icon: "none" });
      const params = uni.getStorageSync("currentDev");
      if (!params || !params.host || !params.dev || !params.appUser || !params.ownerToken) {
        return uni.showToast({ title: "未绑定设备", icon: "none" });
      }
      if (params.claimPending) {
        return uni.showToast({ title: "绑定校验中，请稍后", icon: "none" });
      }
      uni.showModal({
        title: "固件更新",
        content: "模块将重启并联网检查固件更新。有新版本会自动下载安装，约 1~3 分钟，期间无法远程控车。",
        success: (res) => {
          if (!res.confirm) return;
          uni.showLoading({ title: "连接中…", mask: true });
          // 新固件认 firmware_update，同时带上 reboot 兼容旧固件（旧固件只认 reboot 写 OTA 标记）
          sendCmdTemp(params, { firmware_update: true, reboot: true }).then((r) => {
            uni.hideLoading();
            if (!r || !r.authOk) return uni.showToast({ title: "账号校验失败", icon: "none" });
            if (!r.online) return uni.showToast({ title: "设备离线，指令未发送", icon: "none" });
            if (!r.ok || (r.code && r.code !== 200)) return uni.showToast({ title: r.code === 403 ? "绑定已失效，请重新扫码" : "指令未确认", icon: "none" });
            uni.showToast({ title: "已下发，重新联网后自动检查更新", icon: "none" });
          }).catch(() => { uni.hideLoading(); uni.showToast({ title: "连接失败", icon: "none" }); });
        }
      });
    },
    resetModule() {
      if (this.isShare) return uni.showToast({ title: "仅车主可重启模块", icon: "none" });
      const params = uni.getStorageSync("currentDev");
      if (!params || !params.host || !params.dev || !params.appUser || !params.ownerToken) {
        return uni.showToast({ title: "未绑定设备", icon: "none" });
      }
      if (params.claimPending) {
        return uni.showToast({ title: "绑定校验中，请稍后", icon: "none" });
      }
      uni.showModal({
        title: "模块重启",
        content: "确认远程重启模块？（仅重启恢复连接，不检查固件更新，约30秒恢复）",
        success: (res) => {
          if (!res.confirm) return;
          uni.showLoading({ title: "连接中…", mask: true });

          sendCmdTemp(params, { reboot: true }).then((r) => {
            uni.hideLoading();
            if (!r || !r.authOk) return uni.showToast({ title: "账号校验失败", icon: "none" });
            if (!r.online) return uni.showToast({ title: "设备离线，指令未发送", icon: "none" });
            if (!r.ok || (r.code && r.code !== 200)) return uni.showToast({ title: r.code === 403 ? "绑定已失效，请重新扫码" : "指令未确认", icon: "none" });
            uni.showToast({ title: "重启指令已下发" });
          }).catch(() => { uni.hideLoading(); uni.showToast({ title: "连接失败", icon: "none" }); });
        }
      });
    },
    compareAppVersion(a, b) {
      const pa = String(a || "").replace(/^v/i, "").split(/[.\-+_]/).map((x) => parseInt(x, 10) || 0);
      const pb = String(b || "").replace(/^v/i, "").split(/[.\-+_]/).map((x) => parseInt(x, 10) || 0);
      const n = Math.max(pa.length, pb.length);
      for (let i = 0; i < n; i++) {
        const d = (pa[i] || 0) - (pb[i] || 0);
        if (d !== 0) return d > 0 ? 1 : -1;
      }
      return 0;
    },
    checkAppUpdate() {
      const current = this.appVersion || "1.0.91";
      // 可选：在本地存储 appUpdateManifestUrl 配置版本清单地址，返回 JSON：{ version, url, note }
      let manifestUrl = "";
      try { manifestUrl = String(uni.getStorageSync("appUpdateManifestUrl") || "").trim(); } catch (e) {}
      if (!manifestUrl) manifestUrl = DEFAULT_APP_UPDATE_MANIFEST_URL;
      if (!manifestUrl) {
        uni.showModal({
          title: "APP更新",
          content: "当前 APP 版本：v" + current + "。尚未配置 APP 更新清单地址，请安装新版安装包进行更新。",
          showCancel: false
        });
        return;
      }
      uni.showLoading({ title: "检查更新…", mask: true });
      uni.request({
        url: manifestUrl,
        method: "GET",
        dataType: "json",
        timeout: 8000,
        success: (res) => {
          uni.hideLoading();
          const d = (res && res.data) || {};
          const latest = String(d.version || d.versionName || "").trim();
          const apkUrl = String(d.url || d.apkUrl || d.downloadUrl || "").trim();
          const note = String(d.note || d.desc || d.description || "").trim();
          if (!latest) return uni.showToast({ title: "更新清单格式错误", icon: "none" });
          if (this.compareAppVersion(latest, current) <= 0) {
            uni.showModal({ title: "APP更新", content: "当前已是最新版本（v" + current + "）", showCancel: false });
            return;
          }
          if (!apkUrl) return uni.showToast({ title: "未提供下载地址", icon: "none" });
          uni.showModal({
            title: "发现新版本 v" + latest,
            content: (note ? note + "\n\n" : "") + "当前 v" + current + "，是否打开下载链接？",
            confirmText: "下载",
            success: (r) => {
              if (!r.confirm) return;
              // Android：用系统浏览器打开下载地址，下载完手动安装（无需额外权限配置）
              // iOS：无法安装 apk，只能走 TestFlight / App Store
              // #ifdef APP-PLUS
              let platform = "";
              try { platform = String(uni.getSystemInfoSync().platform || ""); } catch (e) {}
              if (platform !== "android") {
                uni.showModal({
                  title: "APP更新",
                  content: "iOS 端不能直接安装安装包，请通过 TestFlight / App Store 更新。",
                  showCancel: false
                });
                return;
              }
              try { plus.runtime.openURL(apkUrl); } catch (e) { uni.showToast({ title: "打开下载链接失败", icon: "none" }); }
              // #endif
              // #ifndef APP-PLUS
              uni.showToast({ title: "请在手机浏览器打开下载地址", icon: "none" });
              // #endif
            }
          });
        },
        fail: () => {
          uni.hideLoading();
          uni.showToast({ title: "检查更新失败，请检查网络", icon: "none" });
        }
      });
    }
  }
};
</script>

<style scoped>
.page {
  padding: 24rpx;
  padding-bottom: calc(24rpx + env(safe-area-inset-bottom, 0px));
  box-sizing: border-box;
  min-height: 100vh;
  min-height: 100dvh;
  background: var(--bg-grad);
  font-family: var(--font-family, -apple-system, BlinkMacSystemFont, "PingFang SC", "Helvetica Neue", sans-serif);
}
.card {
  background: var(--glass-grad, var(--card));
  border: var(--sticker-line, 1rpx solid var(--card-line));
  border-radius: var(--card-radius, 16rpx);
  padding: 8rpx 24rpx 24rpx;
  margin-bottom: 22rpx;
  box-shadow: var(--card-shadow, 0 10rpx 26rpx rgba(0, 0, 0, 0.18));
}
.group-title {
  font-size: 24rpx;
  color: var(--text-muted, #7c8594);
  padding: 20rpx 0 8rpx;
}
.row {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 24rpx 0;
  border-bottom: 1rpx solid var(--card-line);
}
.row:last-child {
  border-bottom: none;
}
.row:active {
  background: var(--glass, rgba(255, 255, 255, 0.06));
}
.row-text {
  flex: 1;
  min-width: 0;
  padding-right: 16rpx;
  display: flex;
  flex-direction: column;
}
.name {
  font-size: 30rpx;
  color: var(--text, #e9edf3);
  word-break: break-word;
}
.desc {
  font-size: 22rpx;
  color: var(--text-muted, #7c8594);
  margin-top: 4rpx;
  word-break: break-word;
}
.arrow {
  color: var(--accent);
  font-size: 34rpx;
  line-height: 1;
}
.version-row {
  padding: 24rpx 0;
}
.version-row:active {
  background: transparent;
}
.version-val {
  font-size: 26rpx;
  color: var(--text-muted, #7c8594);
  flex-shrink: 0;
}
.power-mode-list {
  padding: 4rpx 0;
}
.pm-item {
  display: flex;
  align-items: center;
  padding: 22rpx 0;
  border-bottom: 1rpx solid var(--card-line);
}
.pm-item:last-child {
  border-bottom: none;
}
.pm-item.disabled {
  opacity: 0.55;
}
.pm-item:active {
  background: var(--glass, rgba(255, 255, 255, 0.06));
}
.pm-text {
  flex: 1;
  min-width: 0;
  padding-right: 16rpx;
  display: flex;
  flex-direction: column;
}
.pm-radio {
  width: 36rpx;
  height: 36rpx;
  border-radius: 50%;
  border: 2rpx solid var(--text-muted, #7c8594);
  box-sizing: border-box;
  display: flex;
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
}
.pm-radio.on {
  border-color: var(--accent);
}
.pm-dot {
  width: 18rpx;
  height: 18rpx;
  border-radius: 50%;
  background: var(--accent);
}
.pm-note {
  font-size: 22rpx;
  color: var(--text-muted, #7c8594);
  padding: 6rpx 0 2rpx;
  line-height: 1.5;
}


.cal-mask {
  position: fixed;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  z-index: 120;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 24rpx;
  box-sizing: border-box;
  background: rgba(0, 0, 0, 0.55);
}
.cal-dlg {
  width: 640rpx;
  max-width: 100%;
  box-sizing: border-box;
  padding: 26rpx 24rpx 22rpx;
  border-radius: var(--card-radius, 24rpx);
  background: var(--card, #1b212c);
  border: 1rpx solid var(--card-line, rgba(255, 255, 255, 0.08));
  box-shadow: 0 20rpx 60rpx rgba(0, 0, 0, 0.45);
}
.cal-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding-bottom: 8rpx;
}
.cal-title-row {
  display: flex;
  align-items: center;
  gap: 10rpx;
}
.cal-badge {
  width: 42rpx;
  height: 42rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: 50%;
  background: rgba(var(--accent-rgb), 0.16);
  border: 1rpx solid rgba(var(--accent-rgb), 0.5);
}
.cal-ico {
  font-size: 24rpx;
  line-height: 1;
  color: var(--accent);
}
.cal-title {
  font-size: 30rpx;
  font-weight: 600;
  letter-spacing: 1rpx;
  color: var(--text, #e9edf3);
}
.cal-close {
  width: 48rpx;
  height: 48rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: 50%;
  background: var(--glass-weak, rgba(255, 255, 255, 0.05));
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.08));
}
.cal-close-t {
  font-size: 20rpx;
  color: var(--text-muted, rgba(233, 237, 243, 0.55));
}
.cal-body {
  display: flex;
  align-items: stretch;
  gap: 16rpx;
  margin-top: 14rpx;
}
.cal-toggle-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-top: 14rpx;
  padding: 14rpx 18rpx;
  border-radius: 18rpx;
  background: var(--glass-weak, rgba(255, 255, 255, 0.045));
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.08));
}
.cal-toggle-name {
  font-size: 26rpx;
  font-weight: 600;
  color: var(--text, #e9edf3);
}
.cal-now {
  flex: 1;
  min-width: 0;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  padding: 18rpx 12rpx;
  border-radius: 22rpx;
  background: var(--glass-weak, rgba(255, 255, 255, 0.045));
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.08));
}
.cal-now-label {
  font-size: 20rpx;
  color: var(--text-dim, rgba(233, 237, 243, 0.45));
}
.cal-now-val-row {
  display: flex;
  align-items: baseline;
  gap: 4rpx;
  margin-top: 8rpx;
}
.cal-now-val {
  font-size: 64rpx;
  font-weight: 700;
  line-height: 1;
  color: var(--text, #ffffff);
  text-shadow: 0 2rpx 12rpx rgba(var(--accent-rgb), 0.35);
}
.cal-now-unit {
  font-size: 20rpx;
  color: var(--text-muted, rgba(233, 237, 243, 0.6));
}
.cal-info {
  flex: 1.15;
  min-width: 0;
  display: flex;
  flex-direction: column;
  justify-content: center;
  gap: 12rpx;
}
.cal-info-row {
  display: flex;
  flex-direction: column;
  gap: 4rpx;
  padding: 14rpx 16rpx;
  border-radius: 18rpx;
  background: var(--glass-weak, rgba(255, 255, 255, 0.045));
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.08));
}
.cal-info-lb {
  font-size: 20rpx;
  color: var(--text-dim, rgba(233, 237, 243, 0.45));
}
.cal-info-val {
  font-size: 28rpx;
  font-weight: 600;
  color: var(--text-soft, rgba(233, 237, 243, 0.9));
}
.cal-info-val.accent {
  color: var(--accent);
}
.cal-actions {
  display: flex;
  gap: 14rpx;
  margin-top: 20rpx;
}
.cal-btn {
  flex: 1;
  height: 76rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: var(--pill-radius, 999rpx);
  background: var(--glass, rgba(255, 255, 255, 0.06));
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.1));
}
.cal-btn:active {
  opacity: 0.75;
}
.cal-btn.disabled {
  opacity: 0.38;
  pointer-events: none;
}
.cal-btn.primary {
  background: var(--accent-grad, var(--accent));
  border-color: transparent;
}
.cal-btn-t {
  font-size: 25rpx;
  font-weight: 600;
  color: var(--text, #e9edf3);
}
.cal-btn.primary .cal-btn-t {
  color: var(--on-accent, #ffffff);
}

.brand-mask {
  position: fixed;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  z-index: 99;
  display: flex;
  align-items: center;
  justify-content: center;
  background: rgba(0, 0, 0, 0.5);
}
.brand-dlg {
  width: 560rpx;
  box-sizing: border-box;
  padding: 30rpx 28rpx 24rpx;
  border-radius: var(--card-radius, 24rpx);
  background: var(--card, #1b212c);
  border: 1rpx solid var(--card-line, rgba(255, 255, 255, 0.08));
  box-shadow: 0 20rpx 60rpx rgba(0, 0, 0, 0.4);
}
.brand-title {
  font-size: 28rpx;
  font-weight: 600;
  color: var(--text, #e9edf3);
}
.brand-input {
  margin-top: 20rpx;
  height: 82rpx;
  padding: 0 20rpx;
  border-radius: var(--btn-radius-sm, 14rpx);
  background: var(--glass, rgba(255, 255, 255, 0.06));
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.1));
  color: var(--text, #e9edf3);
  font-size: 28rpx;
}
.brand-ph {
  color: var(--text-dim, rgba(233, 237, 243, 0.4));
}
.brand-btns {
  display: flex;
  gap: 16rpx;
  margin-top: 24rpx;
}
.brand-btn {
  flex: 1;
  height: 76rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: var(--pill-radius, 999rpx);
  background: var(--glass, rgba(255, 255, 255, 0.06));
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.1));
}
.brand-btn.ok {
  background: var(--accent-grad, var(--accent));
  border-color: transparent;
}
.brand-btn-t {
  font-size: 26rpx;
  font-weight: 600;
  color: var(--text, #e9edf3);
}
.brand-btn.ok .brand-btn-t {
  color: var(--on-accent, #ffffff);
}

.share-dlg {
  max-height: 86vh;
  overflow-y: auto;
}
.share-modal-body {
  display: flex;
  flex-direction: column;
  align-items: center;
  margin-top: 12rpx;
}
.share-panel {
  display: flex;
  flex-direction: column;
  align-items: center;
  padding: 18rpx 0 8rpx;
  border-top: 1rpx solid var(--card-line);
}
.share-qr {
  background: #ffffff;
  border-radius: 12rpx;
}
.share-warn {
  margin-top: 14rpx;
  font-size: 24rpx;
  font-weight: 600;
  color: var(--warn, #ff9f43);
}
.share-code {
  margin-top: 12rpx;
  width: 100%;
  box-sizing: border-box;
  padding: 16rpx;
  border-radius: 12rpx;
  background: var(--glass, rgba(255, 255, 255, 0.06));
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.1));
  font-size: 20rpx;
  color: var(--text-muted, #7c8594);
  word-break: break-all;
  line-height: 1.5;
}
.share-btn {
  margin-top: 16rpx;
  width: 100%;
  height: 76rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: var(--pill-radius, 999rpx);
  background: var(--accent-grad, var(--accent));
}
.share-btn-t {
  font-size: 26rpx;
  font-weight: 600;
  color: var(--on-accent, #ffffff);
}
.share-note {
  margin-top: 14rpx;
  font-size: 20rpx;
  color: var(--text-muted, #7c8594);
  line-height: 1.6;
}
.calib-row {
  display: flex;
  gap: 16rpx;
  padding: 4rpx 0 20rpx;
}
.calib-btn {
  flex: 1;
  height: 68rpx;
  border-radius: var(--btn-radius-sm, 14rpx);
  background: var(--accent-grad, var(--accent));
  display: flex;
  align-items: center;
  justify-content: center;
}
.calib-btn:active {
  opacity: 0.82;
}
.calib-btn.ghost {
  background: var(--glass, rgba(255, 255, 255, 0.06));
  border: 1rpx solid var(--card-line, rgba(255, 255, 255, 0.12));
}
.calib-btn-t {
  font-size: 24rpx;
  font-weight: 600;
  color: var(--on-accent, #ffffff);
}
.calib-btn.ghost .calib-btn-t {
  color: var(--text, #e9edf3);
}
</style>
