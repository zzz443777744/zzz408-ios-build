<template>
  <view class="container">

    <view class="status-card">
      <view class="status-title">蓝牙控车状态</view>
      <view class="status-line">
        <view class="dot" :class="{ on: blePaired }"></view>
        <text>{{ bleConnected ? (blePaired ? "已配对" : "已连接·待配对") : "未连接" }}</text>
      </view>
      <view class="hint" v-if="bleDeviceId">MAC: {{ bleDeviceId }}</view>
    </view>

    <view class="card">
      <button class="btn primary" @click="startSearch">搜索设备</button>
      <view class="dev-list" v-if="bleDeviceList.length">
        <view class="dev-item" v-for="d in bleDeviceList" :key="d.deviceId" @click="connectBleDevice(d)">
          <view class="dev-name">{{ d.name || "（未命名设备）" }}</view>
          <view class="dev-mac">{{ d.deviceId }}</view>
        </view>
      </view>
      <view class="dev-list" v-else-if="searching">
        <view class="dev-item muted">正在扫描附近蓝牙设备...</view>
      </view>
    </view>

    <view class="card">
      <view class="op-title">操作</view>
      <view class="op-row" @click="resetBlePair">
        <text class="op-name">解除蓝牙配对</text>
      </view>
      <view class="op-row" @click="disconnectBle">
        <text class="op-name danger">断开蓝牙</text>
      </view>
    </view>
  </view>
</template>

<script>
import { ensureBlePermissions } from "@/utils/ble-perm.js";
import { ownerFp } from "@/utils/cloud.js";

function getBleKey() {
  // 只认绑定码里的 bleKey，不再按 device 名推导（推导规律公开，等于没有密钥）
  const d = uni.getStorageSync("currentDev") || {};
  return d.bleKey ? String(d.bleKey) : "";
}
// 与首页/原生保活一致，发送不带指纹的兼容认证行（当前固件不强制校验指纹，旧固件不识别第三段）
function bleAuthLine() {
  const key = uni.getStorageSync("bleToken") || getBleKey();
  if (!key) return "";
  return "auth " + key;
}

// uni-app 的蓝牙事件为全局监听且没有解绑 API：整个进程只注册一次，再分发给当前蓝牙页，
// 避免每次进入蓝牙页重复注册导致旧页面回调残留、重复处理数据。
let blePageRef = null;
let bleGlobalBound = false;
function ensureBleGlobalListeners() {
  if (bleGlobalBound) return;
  bleGlobalBound = true;
  uni.onBluetoothDeviceFound((res) => {
    const p = blePageRef;
    if (!p || !p.searching) return;
    const devs = (res && res.devices) || [];
    devs.forEach((device) => {
      if (!device.name && !device.deviceId) return;
      const found = p.bleDeviceList.find(item => item.deviceId === device.deviceId);
      if (!found) {
        p.bleDeviceList.push(device);
        console.log('[BLE] 发现设备:', device.name || '(无名称)', device.deviceId, 'rssi=' + (device.RSSI != null ? device.RSSI : '?'));
      }
    });
  });
  uni.onBLECharacteristicValueChange((res3) => {
    const p = blePageRef;
    if (!p) return;
    if (res3 && res3.deviceId === p.bleDeviceId) p.handleBleData(res3.value);
  });
  uni.onBLEConnectionStateChange((res) => {
    const p = blePageRef;
    if (!p || !res || res.deviceId !== p.bleDeviceId) return;
    if (!res.connected) {
      p.bleConnected = false;
      p.blePaired = false;
      p.authKeyAttempts = 0;
      clearTimeout(p.bleAuthTimer);
      p.bleAuthTimer = null;
      p.bleServiceId = "";
      p.bleWriteCharId = "";
    }
  });
}

export default {
  data() {
    return {
      bleConnected: false,
      blePaired: false,
      bleDeviceId: "",
      bleDeviceList: [],
      searching: false,
      bleServiceId: "",
      bleWriteCharId: "",
      bleNotifyBound: false,
      // 写特征只支持「无响应写」时必须退回无响应写，否则 write 类型必然失败
      bleWriteNoRespOnly: false,
      bleAuthTimer: null,
      bleAuthDelayTimer: null,
      authKeyAttempts: 0,
      bleTextBuf: "",
      searchRetryTimer: null,
      scanStopTimer: null,
      directRetryTimer: null,
      bleDeviceFoundBound: false
    };
  },
  async onLoad() {
    blePageRef = this;
    ensureBleGlobalListeners();
    const permOk = await ensureBlePermissions();
    if (!permOk) {
      uni.showToast({ title: "请允许蓝牙/附近设备权限", icon: "none" });
    }

    const savedId = uni.getStorageSync("bleAutoDeviceId");
    // 必须先初始化蓝牙适配器，再查询已连接设备；否则首次进入页面 getConnectedBluetoothDevices 会直接报 not init
    uni.openBluetoothAdapter({
      success: () => {
        uni.getConnectedBluetoothDevices({
          success: (res) => {
            const devs = (res && res.devices) || [];
            console.log('[BLE] 已连接设备:', JSON.stringify(devs));

            const target = savedId ? devs.find(d => d.deviceId === savedId) : null;
            if (target) {
              this.bleConnected = true;
              this.bleDeviceId = target.deviceId;
              uni.setStorageSync("bleAuto", true);
              uni.setStorageSync("bleAutoDeviceId", target.deviceId);
              this.getBleServices(target.deviceId);
            } else if (savedId) {
              uni.createBLEConnection({
                deviceId: savedId,
                success: () => {
                  this.bleConnected = true;
                  this.bleDeviceId = savedId;
                  uni.setStorageSync("bleAuto", true);
                  uni.setStorageSync("bleAutoDeviceId", savedId);
                  this.getBleServices(savedId);
                },
                fail: () => {
                  console.log("[BLE] 直连MAC失败, 3s后重试(系统连接残留需释放)");
                  this.directConnectRetry(savedId, 0);
                }
              });
            } else {
              this.startSearch();
            }
          },
          fail: () => {
            if (savedId) {
              uni.createBLEConnection({
                deviceId: savedId,
                success: () => {
                  this.bleConnected = true;
                  this.bleDeviceId = savedId;
                  uni.setStorageSync("bleAuto", true);
                  uni.setStorageSync("bleAutoDeviceId", savedId);
                  this.getBleServices(savedId);
                },
                fail: () => { this.directConnectRetry(savedId, 0); }
              });
            } else {
              this.startSearch();
            }
          }
        });
      },
      fail: () => {
        uni.showToast({ title: "蓝牙未开启或不可用", icon: "none" });
      }
    });
  },
  onShow() {
    blePageRef = this;
    ensureBleGlobalListeners();
  },
  onHide() {
    if (blePageRef === this) blePageRef = null;
    this.stopScanTimers();
  },
  onUnload() {
    if (blePageRef === this) blePageRef = null;
    this.stopScanTimers();
  },
  methods: {
    stopScanTimers() {
      clearTimeout(this.bleAuthTimer);
      clearTimeout(this.bleAuthDelayTimer);
      clearTimeout(this.searchRetryTimer);
      clearTimeout(this.scanStopTimer);
      clearTimeout(this.directRetryTimer);
      this.bleAuthTimer = null;
      this.bleAuthDelayTimer = null;
      this.searchRetryTimer = null;
      this.scanStopTimer = null;
      this.directRetryTimer = null;
      try { uni.stopBluetoothDevicesDiscovery({ success() {}, fail() {} }); } catch (e) {}
      this.searching = false;
    },
    directConnectRetry(savedId, attempt) {
      clearTimeout(this.directRetryTimer);
      const that = this;
      uni.createBLEConnection({
        deviceId: savedId,
        success: () => {
          that.bleConnected = true;
          that.bleDeviceId = savedId;
          uni.setStorageSync("bleAuto", true);
          uni.setStorageSync("bleAutoDeviceId", savedId);
          that.getBleServices(savedId);
        },
        fail: () => {
          if (attempt < 2) {
            clearTimeout(that.directRetryTimer);
            that.directRetryTimer = setTimeout(() => { that.directRetryTimer = null; that.directConnectRetry(savedId, attempt + 1); }, 5000);
          } else {
            console.log("[BLE] 直连MAC多次失败, 走搜索");
            that.startSearch();
          }
        }
      });
    },
    startSearch() {
      ensureBlePermissions().then((ok) => {
        if (!ok) {
          uni.showToast({ title: "请允许蓝牙/附近设备权限", icon: "none" });
          return;
        }
        this.doStartSearch();
      });
    },
    doStartSearch() {
      this.bleDeviceList = [];
      this.searching = true;
      clearTimeout(this.searchRetryTimer);
      clearTimeout(this.scanStopTimer);
      const that = this;

      const beginScan = () => {
        if (!that.searching) return;
        this.doScanWithAdapter();
      };
      if (this.bleConnected && this.bleDeviceId) {
        console.log('[BLE] 搜索前断开当前连接, 等模块恢复广播');
        uni.closeBLEConnection({
          deviceId: this.bleDeviceId,
          complete: () => {
            this.bleConnected = false;
            this.blePaired = false;
            if (!that.searching) return;
            that.scanStopTimer = setTimeout(() => {
              that.scanStopTimer = null;
              beginScan();
            }, 800);
          }
        });
      } else {
        beginScan();
      }
    },
    doScanWithAdapter() {
      const that = this;
      const doScan = () => {
        console.log('[BLE] 开始扫描 startBluetoothDevicesDiscovery');

        uni.stopBluetoothDevicesDiscovery();
        uni.startBluetoothDevicesDiscovery({
          allowDuplicatesKey: true,
          success: () => {
            console.log('[BLE] 扫描已启动');
            clearTimeout(that.scanStopTimer);
            that.scanStopTimer = setTimeout(() => {
              that.scanStopTimer = null;
              uni.stopBluetoothDevicesDiscovery({ success() {}, fail() {} });
              that.searching = false;
              if (!that.bleConnected && !that.bleDeviceList.length) {
                clearTimeout(that.searchRetryTimer);
                that.searchRetryTimer = setTimeout(() => {
                  that.searchRetryTimer = null;
                  const sid = uni.getStorageSync("bleAutoDeviceId");
                  if (sid) {

                    console.log('[BLE] 未发现设备, 直连重试');
                    that.directConnectRetry(sid, 0);
                  } else {
                    console.log('[BLE] 未发现设备, 自动重搜');
                    that.startSearch();
                  }
                }, 8000);
              }
            }, 15000);
          },
          fail: (err) => {
            console.error('[BLE] 扫描启动失败', JSON.stringify(err));
            that.searching = false;

            clearTimeout(that.searchRetryTimer);
            that.searchRetryTimer = setTimeout(() => { that.startSearch(); }, 8000);
          }
        });
      };

      console.log('[BLE] openBluetoothAdapter');
      uni.openBluetoothAdapter({
        success: () => {
          console.log('[BLE] open 成功');
          uni.getBluetoothAdapterState({
            success: (res) => console.log('[BLE] 适配器状态:', JSON.stringify(res)),
            fail: (err) => console.error('[BLE] 适配器状态查询失败', JSON.stringify(err))
          });
          doScan();
        },
        fail: (err) => {
          console.error('[BLE] open 失败', JSON.stringify(err));
          that.searching = false;
          clearTimeout(that.scanStopTimer);
          that.scanStopTimer = null;
          uni.showToast({ title: "蓝牙未开启或不可用", icon: "none" });
        }
      });
    },
    connectBleDevice(device) {
      const that = this;
      uni.showLoading({ title: "连接中..." });
      uni.createBLEConnection({
        deviceId: device.deviceId,
        success() {
          that.stopScanTimers();
          that.bleConnected = true;
          that.bleDeviceId = device.deviceId;
          uni.setStorageSync("bleAuto", true);
          uni.setStorageSync("bleAutoDeviceId", device.deviceId);
          uni.hideLoading();
          uni.showToast({ title: "已连接" });
          that.getBleServices(device.deviceId);
        },
        fail(err) {
          uni.hideLoading();
          uni.showToast({ title: "连接失败", icon: "none" });
          console.error("连接失败", err);
        }
      });
    },
    getBleServices(deviceId) {
      uni.getBLEDeviceServices({
        deviceId,
        success: (res) => {
          let found = false;
          res.services.forEach((svc) => {
            if (found) return;
            uni.getBLEDeviceCharacteristics({
              deviceId,
              serviceId: svc.uuid,
              success: (res2) => {
                const writeCh = res2.characteristics.find((ch) => {
                  const p = ch.properties || {};
                  return p.write || p.writeNoResponse;
                });
                const notifyCh = res2.characteristics.find((ch) => {
                  const p = ch.properties || {};
                  return p.notify || p.indicate;
                });
                if (writeCh && !found) {
                  found = true;
                  this.bleServiceId = svc.uuid;
                  this.bleWriteCharId = writeCh.uuid;
                  const wp = writeCh.properties || {};
                  this.bleWriteNoRespOnly = !wp.write && !!wp.writeNoResponse;
                  if (notifyCh) {
                    if (!this.bleNotifyBound) this.bleNotifyBound = true;
                    uni.notifyBLECharacteristicValueChange({
                      deviceId,
                      serviceId: svc.uuid,
                      characteristicId: notifyCh.uuid,
                      state: true,
                      success: () => {
                        // 必须先绑定 notify 监听再认证，否则固件立即回传的 OK:PAIRED 可能丢失
                        this.authKeyAttempts = 0;
                        this.sendBleAuth();
                      },
                      fail: (err) => {
                        console.error("开启notify失败", err);
                        this.authKeyAttempts = 0;
                        this.sendBleAuth();
                      }
                    });
                  } else {
                    this.sendBleAuth();
                  }
                }
              },
              fail: (err) => console.error("获取特征失败", err)
            });
          });
          setTimeout(() => {
            if (!found) uni.showToast({ title: "未找到控制服务", icon: "none" });
          }, 3000);
        },
        fail: (err) => console.error("获取服务失败", err)
      });
    },

    sendBleAuth(retries = 0) {
      const line = bleAuthLine();
      if (!line) {
        uni.showToast({ title: "该车未配置蓝牙密钥，请重新扫码绑定", icon: "none" });
        return;
      }
      if (retries === 0) {
        clearTimeout(this.bleAuthDelayTimer);
        this.bleAuthDelayTimer = setTimeout(() => {
          this.bleAuthDelayTimer = null;
          this.sendBleCmd(line);
        }, 500);
      } else {
        this.sendBleCmd(line);
      }
      clearTimeout(this.bleAuthTimer);
      this.bleAuthTimer = setTimeout(() => {
        // 与首页一致：首发 0.5s、重试 1.5s、最多 5 次，确保在 9 秒看门狗内完成全部尝试
        if (!this.blePaired && retries < 5) {
          console.log("BLE auth未确认, 重试", retries + 1);
          this.sendBleAuth(retries + 1);
        }
      }, 1500);
    },
    handleBleData(arrayBuffer) {
      const bytes = new Uint8Array(arrayBuffer);
      let text = "";
      for (let i = 0; i < bytes.length; i++) text += String.fromCharCode(bytes[i]);
      this.handleBleText(text);
    },
    handleBleText(text) {
      this.bleTextBuf = (this.bleTextBuf || "") + text;
      let idx;
      while ((idx = this.bleTextBuf.indexOf("\n")) >= 0) {
        const line = this.bleTextBuf.slice(0, idx).trim();
        this.bleTextBuf = this.bleTextBuf.slice(idx + 1);
        if (!line) continue;
        console.log("BLE recv:", line);
        if (line.indexOf("OK:PAIRED ") === 0) {
          const token = line.slice(10).trim();
          if (token) uni.setStorageSync("bleToken", token);
          this.blePaired = true;
          this.authKeyAttempts = 0;
          clearTimeout(this.bleAuthTimer);
        } else if (line === "OK:AUTH") {
          this.blePaired = true;
          this.authKeyAttempts = 0;
          clearTimeout(this.bleAuthTimer);
        } else if (line === "ERR:AUTH_LOCK") {
          this.blePaired = false;
          clearTimeout(this.bleAuthTimer);
          uni.showToast({ title: "尝试次数过多，请 60 秒后重试", icon: "none" });
        } else if (line === "ERR:AUTH") {
          const hadToken = !!uni.getStorageSync("bleToken");
          // 只有「带着 token 认证却被拒」才说明车端已作废它；
          // 本来就没 token 时删除会把别处刚写入的有效 token 一并清掉
          if (hadToken) uni.removeStorageSync("bleToken");
          this.blePaired = false;
          clearTimeout(this.bleAuthTimer);
          const authLine = bleAuthLine();
          if (!authLine) {
            uni.showToast({ title: "该车未配置蓝牙密钥，请重新扫码绑定", icon: "none" });
          } else if (hadToken) {
            // 旧 token 已不在车端：用绑定码+归属指纹重新配对（车端要求连续 3 次失败后才允许重配）
            this.authKeyAttempts = 1;
            this.sendBleCmd(authLine);
            uni.showToast({ title: "令牌失效，正在重新配对", icon: "none" });
          } else if (this.authKeyAttempts < 3) {
            this.authKeyAttempts++;
            this.sendBleCmd(authLine);
          } else {
            uni.showToast({ title: "蓝牙配对失败，请核对绑定码", icon: "none" });
          }
        } else if (line === "ERR:AUTH_NOKEY") {
          this.blePaired = false;
          clearTimeout(this.bleAuthTimer);
          uni.showToast({ title: "该车未配置蓝牙密钥，请重新扫码绑定", icon: "none" });
        } else if (line === "ERR:NOT_PAIRED") {
          this.blePaired = false;
          this.authKeyAttempts = 0;
          this.sendBleAuth();
          uni.showToast({ title: "蓝牙未配对，正在重新配对", icon: "none" });
        } else if (line === "OK:UNPAIRED") {
          uni.removeStorageSync("bleToken");
          this.blePaired = false;
          this.authKeyAttempts = 0;
          uni.showToast({ title: "已解除配对" });
        }
      }
    },

    resetBlePair() {
      if (this.sendBleCmd("unpair")) {

        uni.showToast({ title: "已发送，等待设备确认", icon: "none" });
      } else {
        uni.showToast({ title: "请先连接蓝牙", icon: "none" });
      }
    },
    disconnectBle() {
      if (this.bleDeviceId) {
        uni.closeBLEConnection({ deviceId: this.bleDeviceId });
      }
      uni.closeBluetoothAdapter();
      this.bleConnected = false;
      this.bleDeviceId = "";
      this.bleServiceId = "";
      this.bleWriteCharId = "";

      uni.showToast({ title: "已断开" });
    },
    sendBleCmd(cmd) {
      if (!this.bleConnected || !this.bleDeviceId || !this.bleServiceId || !this.bleWriteCharId) return false;
      const text = cmd + "\n";
      const buf = new ArrayBuffer(text.length);
      const view = new Uint8Array(buf);
      for (let i = 0; i < text.length; i++) view[i] = text.charCodeAt(i);
      uni.writeBLECharacteristicValue({
        deviceId: this.bleDeviceId,
        serviceId: this.bleServiceId,
        characteristicId: this.bleWriteCharId,
        value: buf,
        // 有响应写：写入成功＝链路已确认，失败才能可靠判定并提示重试；
        // 特征不支持有响应写时退回无响应写，避免写入必然失败
        writeType: this.bleWriteNoRespOnly ? "writeNoResponse" : "write",
        success: () => console.log("BLE cmd sent:", cmd),
        fail: (err) => console.error("BLE写失败:", err)
      });
      return true;
    }
  }
};
</script>

<style scoped>
.container {
  padding: 24rpx;
  padding-bottom: calc(24rpx + env(safe-area-inset-bottom, 0px));
  box-sizing: border-box;
  min-height: 100vh;
  min-height: 100dvh;
  background: #0e1116;
}
.status-card {
  background: #1b212c;
  border-radius: 16rpx;
  padding: 24rpx;
  margin-bottom: 20rpx;
}
.status-title {
  font-size: 26rpx;
  color: #7c8594;
  margin-bottom: 16rpx;
}
.status-line {
  display: flex;
  align-items: center;
  gap: 12rpx;
  font-size: 30rpx;
  font-weight: 600;
  color: #e9edf3;
  margin-bottom: 8rpx;
}
.status-line .dot {
  width: 16rpx;
  height: 16rpx;
  border-radius: 50%;
  background: #3d4655;
}
.status-line .dot.on {
  background: #67c23a;
}
.hint {
  margin-top: 12rpx;
  font-size: 22rpx;
  color: #7c8594;
  word-break: break-all;
}
.card {
  background: #1b212c;
  border-radius: 16rpx;
  padding: 24rpx;
  margin-bottom: 20rpx;
}
.btn.primary {
  background: #1b212c;
  color: #58a6ff;
  border: 2rpx solid #409eff;
  box-shadow: 0 0 12rpx rgba(64, 158, 255, 0.35);
  border-radius: 12rpx;
  font-size: 28rpx;
  box-sizing: border-box;
}
.dev-list {
  margin-top: 16rpx;
}
.dev-item {
  padding: 18rpx 12rpx;
  border-bottom: 1rpx solid #2a3242;
}
.dev-item.muted {
  color: #7c8594;
  text-align: center;
}
.dev-name {
  font-size: 28rpx;
  color: #e9edf3;
}
.dev-mac {
  font-size: 22rpx;
  color: #7c8594;
  word-break: break-all;
}
.op-title {
  font-size: 24rpx;
  color: #7c8594;
  margin-bottom: 8rpx;
}
.op-row {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 22rpx 8rpx;
  border-bottom: 1rpx solid #2a3242;
}
.op-row:active {
  background: #242c3a;
}
.op-name {
  font-size: 28rpx;
  color: #e9edf3;
}
.op-name.danger {
  color: #f56c6c;
}
</style>
