<template>
  <view class="app" :class="['theme-' + themeId, { 'has-vd-bg': !!vdBgImage }]" :style="appStyle" @touchstart="onUserActivity">

    <image v-if="vdBgImage" class="vd-bg-img" :src="vdBgImage" mode="aspectFill" />
    <view v-if="vdBgImage" class="vd-bg-shade"></view>

    <template v-if="themeId === 'violet'">
      <view class="top-title vd-top">
        <text class="brand-name">{{ brandName }}</text>
        <view class="vd-top-r">
          <view class="vd-reset-btn" v-if="vdEditing" @click.stop="resetVdLayout"><text class="vd-reset-t">恢复</text></view>
          <view class="vd-edit-btn" :class="{on: vdEditing}" @click.stop="toggleVdEditing"><text class="vd-edit-t">{{ vdEditing ? "完成" : "编辑桌面" }}</text></view>
          <view class="palette-btn" @click="openThemePanel" @touchstart.stop>
            <text class="palette-ico">🎨</text>
          </view>
        </view>
      </view>
      <text class="vd-tip" v-if="vdEditing">拖动顶部胶囊移动 · 右下缩放 · 左上切边框 · 右上隐藏/显示</text>

      <scroll-view class="vd-scroll" :scroll-y="!vdEditing">
        <view class="vd-canvas" :style="vdCanvasStyle">
          <view
            v-for="m in vdModules"
            :key="m.id"
            class="vd-module"
            :class="['vd-mod-' + m.id, {
              editing: vdEditing,
              dragging: vdDragId === m.id,
              capsule: m.capsule,
              'capsule-bordered': m.capsule && vdFrameOf(m.id) !== false,
              borderless: m.capsule && vdFrameOf(m.id) === false,
              'vd-is-hidden': m.capsule && vdIsHidden(m.id)
            }]"
            :style="vdModuleStyle(m.id)"
          >
            <view class="vd-edit-mask" v-if="vdEditing" @click.stop></view>

            <template v-if="m.id === 'car'">
              <image v-if="!customCarImg" class="hero-car vd-car-img" :src="carImg" mode="aspectFit" />
              <image v-else class="hero-bg vd-car-bg" :src="carImg" mode="aspectFill" />
            </template>

            <template v-else-if="m.kind === 'status'">
              <view class="vd-cap-inner" :class="'vd-st-' + m.key">
                <template v-if="m.key === 'engine'">
                  <view class="hs-engine" :class="{ running: carRunning, starting: engineStarting, failed: startFailed && !carRunning && !engineStarting }">
                    <view class="hs-dot"></view>
                    <text class="hs-engine-text">{{ carRunning ? "已启动" : (engineStarting ? "启动中…" : (startFailed ? "启动失败" : "已熄火")) }}</text>
                  </view>
                </template>
                <template v-else-if="m.key === 'lock'">
                  <view v-if="!bound" class="cloud-hint unbound-inline" @click.stop="goBindPage">未绑定</view>
                  <view v-else class="hs-pill hs-lock" :class="carLock === true ? 'locked' : (carLock === false ? 'unlocked' : 'unknown')">
                    <view class="hs-dot"></view>
                    <text class="hs-pill-text">{{ carLock === true ? "已落锁" : (carLock === false ? "未落锁" : "门锁未知") }}</text>
                  </view>
                </template>
                <template v-else-if="m.key === 'update'">
                  <text class="vd-cap-text vd-cap-sub">{{ stateUpdateText }}</text>
                </template>
                <template v-else-if="m.key === 'signal'">
                  <view class="sig-bars" :class="{on: displaySignalBars > 0}">
                    <view class="sig-bar" v-for="i in 5" :key="i" :class="{on: i <= displaySignalBars}"></view>
                  </view>
                </template>
                <template v-else-if="m.key === 'channel'">
                  <view class="vd-cap-dot" :class="{on: channelReady}"></view>
                  <text class="vd-cap-text">{{ channelText }}</text>
                </template>
                <template v-else-if="m.key === 'cloud'">
                  <view class="vd-cap-dot" :class="{on: cloudConnected}" @click.stop="vdCloudTap"></view>
                  <text class="vd-cap-text" :class="{dim: !cloudConnected}" @click.stop="vdCloudTap">{{ vdCloudText }}</text>
                </template>
                <template v-else-if="m.key === 'voltage'">
                  <text class="vd-cap-text vd-cap-val" :class="{warn: !voltageNormal}">{{ voltageDisplay }}</text>
                </template>
                <template v-else-if="m.key === 'rpm'">
                  <text class="vd-cap-text vd-cap-val" :class="{green: carRpm != null && carRunning, dim: carRpm == null}">{{ rpmDisplay }}</text>
                </template>
                <template v-else-if="m.key === 'door'">
                  <text class="vd-cap-text vd-cap-val" :class="doorAlert ? 'orange' : (doorText === '--' ? 'dim' : 'green')">{{ doorText }}</text>
                </template>
              </view>
            </template>

            <view
              v-else-if="m.kind === 'ctrl'"
              class="gcard vd-cap-ctrl"
              :class="[vdCtrlItem(m.key).cls, {
                inflight: vdCtrlItem(m.key).inflight,
                cooling: vdCtrlItem(m.key).cooling,
                hit: vdCtrlItem(m.key).hit,
                interlock: vdCtrlItem(m.key).interlock,
                'vd-ctrl-sm': vdCtrl.size === 'sm',
                'vd-ctrl-lg': vdCtrl.size === 'lg',
                'vd-ctrl-icononly': vdCtrl.iconOnly
              }]"
              @click.stop="handleControlItem(m.key)"
            >
              <image class="gicon" :class="{flash: vdCtrlItem(m.key).flash}" :src="iconSrc(vdCtrlItem(m.key).icon)" mode="aspectFit" />
              <text class="glabel" v-if="!vdCtrl.iconOnly">{{ vdCtrlItem(m.key).label }}</text>
            </view>

            <view v-else-if="m.kind === 'foot'" class="foot-row vd-cap-foot" :class="{inflight: (m.key === 'stop' || m.key === 'ac') && autoTimeInFlight}" @click.stop="vdFootAction(m.key)">
              <view class="fi-dot" :class="m.key === 'ble' || m.key === 'ac' ? 'dot-blue' : (m.key === 'settings' ? 'dot-purple' : 'dot-amber')"></view>
              <text class="fi-t">{{ m.key === 'ble' ? '蓝牙' : (m.key === 'settings' ? '设置' : (m.key === 'stop' ? '熄火' : '开空调')) }}</text>
              <text v-if="m.key === 'stop'" class="fi-val" :class="{on: autoStopMin > 0 && !autoStopCanceled}">{{ autoStopMin > 0 ? autoStopMin + "′" + (autoStopCanceled ? " 已取消" : "") : "关" }}</text>
              <text v-if="m.key === 'ac'" class="fi-val" :class="{on: autoAcMin > 0 && !autoAcCanceled}">{{ autoAcMin > 0 ? autoAcMin + "′" + (autoAcCanceled ? " 已取消" : "") : "关" }}</text>
              <text class="fi-arrow">›</text>
            </view>

            <view v-else-if="m.id === 'ac'" class="ac-card vd-ac-card" :class="{dimmed: !carRunning, on: carRunning && carCtrl.ac.acPower}">
              <view class="ac-head">
                <view class="ac-title-row">
                  <view class="ac-snow" :class="{on: carRunning && carCtrl.ac.acPower}"><image class="ac-snow-i" :src="iconSrc('snowflake')" mode="aspectFit" /></view>
                  <text class="ac-title">空调</text>
                </view>
                <view class="ac-head-r">
                  <text class="ac-badge" :class="{on: carRunning && carCtrl.ac.acPower, boot: huBooting}">{{ huBooting ? "车机启动中" : ((carRunning && carCtrl.ac.acPower) ? "运行中" : "已关闭") }}</text>
                  <view class="ac-toggle" :class="{on: carRunning && carCtrl.ac.acPower, locked: !carRunning}" @click.stop="handleAcPower">
                    <view class="act-ring"><view class="act-bar"></view></view>
                  </view>
                </view>
              </view>
              <view class="ac-split">
                <view class="ac-fb">
                  <view class="ac-fb-temp">
                    <text class="ac-t-num">{{ tempDisplay }}</text>
                    <text class="ac-t-unit">{{ tempUnit }}</text>
                  </view>
                  <view class="ac-fb-bot">
                    <text class="ac-fb-lv" :class="{auto: fanLevelText === 'AUTO'}">{{ fanLevelText }}</text>
                    <text class="ac-fb-ac" :class="{on: carCtrl.ac.acCompressor}">A/C</text>
                  </view>
                </view>
                <view class="ac-ctl">
                  <view class="ac-c-row">
                    <view class="ac-c-grp">
                      <view class="ac-key" :class="{disabled: !tempCtrlEnabled}" @click.stop="tempMinus"><text class="ac-key-s">-</text></view>
                      <view class="ac-key" :class="{disabled: !tempCtrlEnabled}" @click.stop="tempPlus"><text class="ac-key-s">+</text></view>
                    </view>
                  </view>
                  <view class="ac-c-row">
                    <view class="ac-c-grp">
                      <view class="ac-key" :class="{disabled: !acCtrlEnabled}" @click.stop="handleAcCompressor"><text class="ac-key-t">A/C</text></view>
                      <view class="ac-key" :class="{acc: autoFlash, disabled: !acCtrlEnabled}" @click.stop="cycleAuto"><text class="ac-key-t">AUTO</text></view>
                    </view>
                  </view>
                </view>
              </view>
              <view class="ac-more" :class="{disabled: !carRunning}" @click.stop="openAcSheet">
                <text class="ac-more-t">详细控制</text>
                <text class="ac-more-arrow">›</text>
              </view>
            </view>

            <view class="vd-drag-handle" v-if="vdEditing" @touchstart.stop.prevent="vdGestureStart($event, m.id, 'drag')" @touchmove.stop.prevent="vdGestureMove" @touchend.stop="vdGestureEnd" @touchcancel.stop="vdGestureEnd">
              <text class="vd-drag-dots">⋮⋮</text>
            </view>
            <view class="vd-resize-handle" v-if="vdEditing" @touchstart.stop.prevent="vdGestureStart($event, m.id, 'resize')" @touchmove.stop.prevent="vdGestureMove" @touchend.stop="vdGestureEnd" @touchcancel.stop="vdGestureEnd"></view>
            <view class="vd-frame-toggle" v-if="vdEditing && m.id !== 'car'" @click.stop="vdToggleFrame(m.id)">
              <text class="vd-frame-ico">{{ vdFrameOf(m.id) === false ? '▢' : '▣' }}</text>
            </view>
            <view class="vd-hide-toggle" v-if="vdEditing && m.capsule" @click.stop="vdToggleHidden(m.id)">
              <text class="vd-hide-ico">{{ vdIsHidden(m.id) ? '显' : '隐' }}</text>
            </view>
          </view>
        </view>
      </scroll-view>
    </template>

    <template v-else>

    <view class="top-title">
      <text class="brand-name">{{ brandName }}</text>
      <view class="palette-btn" @click="openThemePanel" @touchstart.stop>
        <text class="palette-ico">🎨</text>
      </view>
    </view>

    <view class="hero">

      <image v-if="!customCarImg" class="hero-car" :src="carImg" mode="aspectFit" />
      <image v-else class="hero-bg" :src="carImg" mode="aspectFill" />

      <view class="status-card">
        <view class="status-line" :class="{ unbound: !bound }">
          <view class="hero-status">
            <view class="hs-engine" :class="{ running: carRunning, starting: engineStarting, failed: startFailed && !carRunning && !engineStarting }">
              <view class="hs-dot"></view>
              <text class="hs-engine-text">{{ carRunning ? "已启动" : (engineStarting ? "启动中…" : (startFailed ? "启动失败" : "已熄火")) }}</text>
            </view>
            <view class="hs-pill hs-lock" :class="carLock === true ? 'locked' : (carLock === false ? 'unlocked' : 'unknown')">
              <view class="hs-dot"></view>
              <text class="hs-pill-text">{{ carLock === true ? "已落锁" : (carLock === false ? "未落锁" : "门锁未知") }}</text>
            </view>
            <view class="hs-pill hs-update">
              <text class="hs-pill-text">{{ stateUpdateText }}</text>
            </view>
          </view>
          <view class="status-center" v-if="!bound">
            <view class="cloud-hint unbound-inline" @click.stop="goBindPage">未绑定</view>
          </view>
          <view class="status-dots">
            <view class="sig-bars" :class="{on: displaySignalBars > 0}">
              <view class="sig-bar" v-for="i in 5" :key="i" :class="{on: i <= displaySignalBars}"></view>
            </view>
            <view class="sd" :class="{on: channelReady}">{{ channelText }}</view>
            <view class="sd" :class="{on: cloudConnected}">云</view>
          </view>
        </view>
        <view class="hero-meta aurora-hero-meta" v-if="themeId === 'aurora'">
          <view class="hm-cell" :class="{warn: !voltageNormal}">
            <text class="hm-val">{{ voltageDisplay }}</text>
          </view>
          <view class="hm-cell">
            <text class="hm-val" :class="{green: carRpm != null && carRunning, dim: carRpm == null}">{{ rpmDisplay }}</text>
          </view>
          <view class="hm-cell">
            <text class="hm-val" :class="doorAlert ? 'orange door-alert' : (doorText === '--' ? 'dim' : 'green')">{{ doorText }}</text>
          </view>
        </view>
        <text class="hs-sub" v-if="engineStarting">请稍候，发动机正在点火</text>
        <text class="hs-sub warn" v-else-if="startFailed">未确认着车，请检查车辆后重试</text>
        <view class="cloud-hint sleep" v-if="bound && cloudAsleep" @click.stop="wakeCloud">已休眠 · 点击连接</view>
        <view class="cloud-hint" v-else-if="bound && claimPending">绑定校验中…</view>
        <view class="cloud-hint" v-else-if="bound && !cloudConnected">{{ cloudConnecting ? "连接中…" : ((bleCtrlOn && bleConnected && blePaired) ? "4G离线 · 可蓝牙备用" : "网络异常") }}</view>
      </view>

      <view class="hero-meta">
        <view class="hm-cell" :class="{warn: !voltageNormal}">
          <text class="hm-val">{{ voltageDisplay }}</text>
        </view>
        <view class="hm-cell">
          <text class="hm-val" :class="{green: carRpm != null && carRunning, dim: carRpm == null}">{{ rpmDisplay }}</text>
        </view>
        <view class="hm-cell">
          <text class="hm-val" :class="doorAlert ? 'orange door-alert' : (doorText === '--' ? 'dim' : 'green')">{{ doorText }}</text>
        </view>
      </view>
    </view>

    <view class="ctrl-bar">
      <view class="ctrl-layout-btn" @click="openCtrlLayout">
        <text class="ctrl-layout-ico">⚙</text>
        <text class="ctrl-layout-t">布局</text>
      </view>
    </view>
    <view class="grid" :class="['ctrl-cols-' + ctrlCols, 'ctrl-size-' + ctrlSize, { 'ctrl-icon-only': ctrlIconOnly }]">
      <view
        v-for="it in controlItems"
        :key="it.key"
        class="gcard"
        :class="[it.cls, {inflight: it.inflight, cooling: it.cooling, hit: it.hit, interlock: it.interlock}]"
        @click="handleControlItem(it.key)"
      >
        <image class="gicon" :class="{flash: it.flash}" :src="iconSrc(it.icon)" mode="aspectFit" />
        <text class="glabel" v-if="!ctrlIconOnly">{{ it.label }}</text>
      </view>
    </view>

    <view class="ac-foot-row">

      <view class="ac-card" :class="{dimmed: !carRunning, on: carRunning && carCtrl.ac.acPower}">
        <view class="ac-head">
          <view class="ac-title-row">
            <view class="ac-snow" :class="{on: carRunning && carCtrl.ac.acPower}"><image class="ac-snow-i" :src="iconSrc('snowflake')" mode="aspectFit" /></view>
            <text class="ac-title">空调</text>
          </view>
          <view class="ac-head-r">
            <text class="ac-badge" :class="{on: carRunning && carCtrl.ac.acPower, boot: huBooting}">{{ huBooting ? "车机启动中" : ((carRunning && carCtrl.ac.acPower) ? "运行中" : "已关闭") }}</text>
            <view class="ac-toggle" :class="{on: carRunning && carCtrl.ac.acPower, locked: !carRunning}" @click.stop="handleAcPower">
              <view class="act-ring"><view class="act-bar"></view></view>
            </view>
          </view>
        </view>

        <view class="ac-split">

          <view class="ac-fb">
            <view class="ac-fb-temp">
              <text class="ac-t-num">{{ tempDisplay }}</text>
              <text class="ac-t-unit">{{ tempUnit }}</text>
            </view>
            <view class="ac-fb-bot">
              <text class="ac-fb-lv" :class="{auto: fanLevelText === 'AUTO'}">{{ fanLevelText }}</text>
              <text class="ac-fb-ac" :class="{on: carCtrl.ac.acCompressor}">A/C</text>
            </view>
          </view>

          <view class="ac-ctl">
            <view class="ac-c-row">
              <view class="ac-c-grp">
                <view class="ac-key" :class="{disabled: !tempCtrlEnabled}" @click.stop="tempMinus"><text class="ac-key-s">-</text></view>
                <view class="ac-key" :class="{disabled: !tempCtrlEnabled}" @click.stop="tempPlus"><text class="ac-key-s">+</text></view>
              </view>
            </view>
            <view class="ac-c-row">
              <view class="ac-c-grp">
                <view class="ac-key" :class="{disabled: !acCtrlEnabled}" @click.stop="handleAcCompressor"><text class="ac-key-t">A/C</text></view>
                <view class="ac-key" :class="{acc: autoFlash, disabled: !acCtrlEnabled}" @click.stop="cycleAuto"><text class="ac-key-t">AUTO</text></view>
              </view>
            </view>
          </view>
        </view>

        <view class="ac-more" :class="{disabled: !carRunning}" @click.stop="openAcSheet">
          <text class="ac-more-t">详细控制</text>
          <text class="ac-more-arrow">›</text>
        </view>
      </view>

      <view class="foot">
        <view class="foot-row" @click="goBlePage">
          <view class="fi-dot dot-blue"></view>
          <text class="fi-t">蓝牙</text>
          <text class="fi-arrow">›</text>
        </view>
        <view class="foot-row" @click="goSettings">
          <view class="fi-dot dot-purple"></view>
          <text class="fi-t">设置</text>
          <text class="fi-arrow">›</text>
        </view>
        <view class="foot-row" :class="{inflight: autoTimeInFlight}" @click="openAutoTimeDlg('stop')">
          <view class="fi-dot dot-amber"></view>
          <text class="fi-t">熄火</text>
          <text class="fi-val" :class="{on: autoStopMin > 0 && !autoStopCanceled}">{{ autoStopMin > 0 ? autoStopMin + "′" + (autoStopCanceled ? " 已取消" : "") : "关" }}</text>
          <text class="fi-arrow">›</text>
        </view>
        <view class="foot-row" :class="{inflight: autoTimeInFlight}" @click="openAutoTimeDlg('ac')">
          <view class="fi-dot dot-blue"></view>
          <text class="fi-t">开空调</text>
          <text class="fi-val" :class="{on: autoAcMin > 0 && !autoAcCanceled}">{{ autoAcMin > 0 ? autoAcMin + "′" + (autoAcCanceled ? " 已取消" : "") : "关" }}</text>
          <text class="fi-arrow">›</text>
        </view>
      </view>
    </view>

    </template>

    <view class="ac-dlg-mask" v-if="acSheetVisible" @click="closeAcSheet">
      <view class="ac-dlg" @click.stop>
        <view class="ad-head">
          <view class="ad-title-row">
            <view class="ad-badge" :class="{on: carRunning && carCtrl.ac.acPower}"><text class="ad-ico">❄</text></view>
            <text class="ad-title">空调控制</text>
          </view>
          <view class="ad-close" @click="closeAcSheet"><text class="ad-close-t">✕</text></view>
        </view>

        <view class="ad-body">

          <view class="ad-fb">
            <view class="ad-fb-temp">
              <text class="ad-fb-num">{{ tempDisplay }}</text>
              <text class="ad-fb-unit">{{ tempUnit }}</text>
            </view>
            <view class="ad-fb-bot">
              <view class="ad-fb-row">
                <text class="ad-fb-lb">风量</text>
                <text class="ad-fb-val" :class="{auto: fanLevelText === 'AUTO'}">{{ fanLevelText }}</text>
              </view>
              <view class="ad-fb-row">
                <text class="ad-fb-lb">出风</text>
                <text class="ad-fb-val">{{ windText }}</text>
              </view>
              <text class="ad-fb-ac" :class="{on: carCtrl.ac.acCompressor}">A/C</text>
            </view>
          </view>

          <view class="ad-ctl">
            <view class="ad-c-row">
              <text class="ad-c-lb">温度</text>
              <view class="ad-c-grp">
                <view class="ad-key" :class="{disabled: !tempCtrlEnabled}" @click="tempMinus"><text class="ad-key-s">−</text></view>
                <view class="ad-key" :class="{disabled: !tempCtrlEnabled}" @click="tempPlus"><text class="ad-key-s">+</text></view>
              </view>
            </view>
            <view class="ad-c-row">
              <text class="ad-c-lb">风量</text>
              <view class="ad-c-grp">
                <view class="ad-key" :class="{disabled: !acCtrlEnabled}" @click="fanMinus"><text class="ad-key-s">−</text></view>
                <view class="ad-key" :class="{disabled: !acCtrlEnabled}" @click="fanPlus"><text class="ad-key-s">+</text></view>
              </view>
            </view>
            <view class="ad-c-row">
              <text class="ad-c-lb">出风</text>
              <view class="ad-c-grp">
                <view class="ad-key" :class="{on: windOn.up, disabled: !acCtrlEnabled}" @click="setWind('up')"><text class="ad-key-t">上风</text></view>
                <view class="ad-key" :class="{on: windOn.mid, disabled: !acCtrlEnabled}" @click="setWind('mid')"><text class="ad-key-t">中风</text></view>
                <view class="ad-key" :class="{on: windOn.down, disabled: !acCtrlEnabled}" @click="setWind('down')"><text class="ad-key-t">下风</text></view>
              </view>
            </view>
            <view class="ad-c-row">
              <text class="ad-c-lb">AUTO</text>
              <view class="ad-c-grp">
                <view class="ad-key" :class="{on: autoLast === 1, disabled: !acCtrlEnabled}" @click="sendAuto(1)"><text class="ad-key-t">1</text></view>
                <view class="ad-key" :class="{on: autoLast === 2, disabled: !acCtrlEnabled}" @click="sendAuto(2)"><text class="ad-key-t">2</text></view>
                <view class="ad-key" :class="{on: autoLast === 3, disabled: !acCtrlEnabled}" @click="sendAuto(3)"><text class="ad-key-t">3</text></view>
              </view>
            </view>
            <view class="ad-c-row">
              <text class="ad-c-lb">A/C</text>
              <view class="ad-c-grp">
                <view class="ad-key" :class="{on: carCtrl.ac.acCompressor, disabled: !acCtrlEnabled}" @click="handleAcCompressor"><text class="ad-key-t">A/C</text></view>
              </view>
            </view>
          </view>
        </view>

        <text class="ad-desc">空调关闭时按任意键，车机会自动开启｜出风可多选(上/中/下)，无车机反馈，按本地记录显示</text>
      </view>
    </view>

    <view class="modal-mask" v-if="confirmVisible" @click="closeConfirm">
      <view class="modal-card" @click.stop>
        <view class="modal-icon"><text class="modal-icon-t">!</text></view>
        <text class="modal-title">请确认操作</text>
        <text class="modal-msg">确定要{{ confirmContent }}吗？</text>
        <view class="modal-actions">
          <view class="modal-btn cancel" @click="closeConfirm">取消</view>
          <view class="modal-btn ok" @click="runConfirm">确认</view>
        </view>
      </view>
    </view>

    <view class="modal-mask" v-if="autoTimeVisible" @click="closeAutoTimeDlg">
      <view class="auto-time-card" @click.stop>
        <view class="atm-head">
          <view class="atm-head-txt">
            <text class="atm-title">{{ autoTimeKind === 'stop' ? '自动熄火时间' : '自动开空调时间' }}</text>
            <text class="atm-sub">{{ autoTimeKind === 'stop' ? '远程启动后到点自动熄火' : '远程启动后到点自动开启空调' }}</text>
          </view>
          <view class="atm-close" @click="closeAutoTimeDlg"><text class="atm-close-t">✕</text></view>
        </view>
        <view class="atm-now">
          <text class="atm-now-lb">当前选择</text>
          <text class="atm-now-val">{{ autoTimePick }}<text class="atm-now-unit"> 分钟</text></text>
        </view>
        <view class="atm-wheel-box">
          <scroll-view class="atm-wheel-scroll" scroll-y :scroll-top="autoTimeScrollTop" @scroll="onAutoTimeScroll">
            <view class="atm-wheel-pad"></view>
            <view class="atm-wheel-item" v-for="m in autoTimeItems" :key="m">
              <text class="atm-wheel-t">{{ m }}</text>
              <text class="atm-wheel-unit">分钟</text>
            </view>
            <view class="atm-wheel-pad"></view>
          </scroll-view>
          <view class="atm-wheel-fade top"></view>
          <view class="atm-wheel-fade bottom"></view>
          <view class="atm-wheel-indicator"></view>
        </view>
        <text class="atm-hint">{{ autoTimeHint }}</text>
        <view class="atm-actions">
          <view class="atm-btn off" @click="saveAutoTime(0)">关闭</view>
          <view class="atm-btn ok" @click="saveAutoTime(autoTimePick)">确定 {{ autoTimePick }} 分钟</view>
        </view>
      </view>
    </view>

    <view class="ac-dlg-mask" v-if="themePanelVisible" @click="closeThemePanel">
      <view class="ac-dlg theme-dlg" @click.stop>
        <view class="ad-head">
          <view class="ad-title-row">
            <view class="ad-badge on"><text class="ad-ico">🎨</text></view>
            <text class="ad-title">主题外观</text>
          </view>
          <view class="ad-close" @click="closeThemePanel"><text class="ad-close-t">✕</text></view>
        </view>
        <view class="theme-section">
          <text class="theme-sec-title">主题颜色</text>
          <view class="theme-colors">
            <view class="color-item"
              v-for="t in colorThemes"
              :key="t.id"
              :class="{ active: themeId === t.id }"
              @click="pickHomeTheme(t.id)"
            >
              <view class="color-dot" :style="{ background: t.vars['--bg-grad'] }">
                <view class="color-accent" :style="{ background: t.swatches[2] }"></view>
              </view>
              <text class="color-name">{{ t.name }}</text>
              <view class="color-check" v-if="themeId === t.id"><text class="color-check-t">✓</text></view>
            </view>
          </view>
        </view>
        <view class="theme-section">
          <text class="theme-sec-title">整体背景图</text>
          <view class="layout-seg">
            <view class="seg-btn" @click.stop="pickVdBgImage"><text class="seg-t">选择图片</text></view>
            <view class="seg-btn" v-if="vdBgImage" @click.stop="clearVdBgImage"><text class="seg-t">恢复默认背景</text></view>
          </view>
        </view>
        <view class="theme-section" v-if="themeId === 'violet'">
          <text class="theme-sec-title">一坨 · 车辆控制图标</text>
          <view class="layout-seg">
            <view class="seg-btn" :class="{active: !vdCtrl.iconOnly}" @click.stop="vdSetCtrlIconOnly(false)"><text class="seg-t">图标 + 文字</text></view>
            <view class="seg-btn" :class="{active: vdCtrl.iconOnly}" @click.stop="vdSetCtrlIconOnly(true)"><text class="seg-t">仅图标</text></view>
          </view>
        </view>
        <view class="theme-section">
          <text class="theme-sec-title">字体</text>
          <view class="font-list">
            <view class="font-item" v-for="f in fontOptions" :key="f.id" :class="{ active: appFontId === f.id }" @click="pickHomeFont(f.id)">
              <text class="font-item-name" :style="{ fontFamily: f.family }">{{ f.name }}</text>
              <text class="font-item-demo" :style="{ fontFamily: f.family }">已熄火 已落锁</text>
              <text class="font-item-check" v-if="appFontId === f.id">✓</text>
            </view>
          </view>
        </view>
        <view class="theme-done" @click="closeThemePanel"><text class="theme-done-t">完成</text></view>
      </view>
    </view>

    <view class="ac-dlg-mask" v-if="ctrlLayoutVisible" @click="closeCtrlLayout">
      <view class="ac-dlg theme-dlg ctrl-dlg" @click.stop>
        <view class="ad-head">
          <view class="ad-title-row">
            <view class="ad-badge on"><text class="ad-ico">⚙</text></view>
            <text class="ad-title">车辆控制布局</text>
          </view>
          <view class="ad-close" @click="closeCtrlLayout"><text class="ad-close-t">✕</text></view>
        </view>
        <view class="theme-section">
          <text class="theme-sec-title">排列方式</text>
          <view class="layout-seg">
            <view class="seg-btn" :class="{active: ctrlCols === 2}" @click="setCtrlCols(2)"><text class="seg-t">两行（2×2）</text></view>
            <view class="seg-btn" :class="{active: ctrlCols === 4}" @click="setCtrlCols(4)"><text class="seg-t">一行（1×4）</text></view>
          </view>
        </view>
        <view class="theme-section">
          <text class="theme-sec-title">卡片大小</text>
          <view class="layout-seg">
            <view class="seg-btn" :class="{active: ctrlSize === 'sm'}" @click="setCtrlSize('sm')"><text class="seg-t">小</text></view>
            <view class="seg-btn" :class="{active: ctrlSize === 'std'}" @click="setCtrlSize('std')"><text class="seg-t">标准</text></view>
            <view class="seg-btn" :class="{active: ctrlSize === 'lg'}" @click="setCtrlSize('lg')"><text class="seg-t">大</text></view>
          </view>
        </view>
        <view class="theme-section">
          <text class="theme-sec-title">显示内容</text>
          <view class="layout-seg">
            <view class="seg-btn" :class="{active: !ctrlIconOnly}" @click="setCtrlIconOnly(false)"><text class="seg-t">图标 + 文字</text></view>
            <view class="seg-btn" :class="{active: ctrlIconOnly}" @click="setCtrlIconOnly(true)"><text class="seg-t">仅图标</text></view>
          </view>
        </view>
        <view class="theme-section">
          <text class="theme-sec-title">卡片位置（上移 / 下移调整顺序）</text>
          <view class="order-list">
            <view class="order-item" v-for="(it, idx) in ctrlOrderItems" :key="it.key">
              <image class="order-icon" :src="iconSrc(it.icon)" mode="aspectFit" />
              <text class="order-name">{{ it.name }}</text>
              <view class="order-arrow" :class="{disabled: idx === 0}" @click.stop="moveCtrlItem(idx, -1)"><text class="order-arrow-t">↑</text></view>
              <view class="order-arrow" :class="{disabled: idx === ctrlOrderItems.length - 1}" @click.stop="moveCtrlItem(idx, 1)"><text class="order-arrow-t">↓</text></view>
            </view>
          </view>
        </view>
        <view class="ctrl-dlg-actions">
          <view class="ctrl-reset" @click="resetCtrlLayout"><text class="ctrl-reset-t">恢复默认</text></view>
          <view class="theme-done ctrl-done" @click="closeCtrlLayout"><text class="theme-done-t">完成</text></view>
        </view>
      </view>
    </view>

    <view class="bottom-safe"></view>
  </view>
</template>

<script>

import { mqttConnect, mqttDisconnect, mqttIsConnected, mqttReconnectNow, publishCmd, publishCmdAck, clearBindingStorage, ownerFp, genOwnerToken } from "@/utils/cloud.js";
import { THEMES, themeStyle, applyNavTheme } from "@/utils/theme.js";
import { ensureBlePermissions } from "@/utils/ble-perm.js";
// #ifdef APP-PLUS
import { startP408KeepAlive, stopP408KeepAlive, isP408KeepAliveRunning, startP408BgPassive, stopP408BgPassive, getP408BgState, getP408BgToken, setP408BgToken, getP408BgMac, appendP408BgLog, isP408BgActive, clearP408BgPendingLock, updateP408WidgetState, updateP408WidgetCarImage, updateP408WidgetMqttConfig } from "@/uni_modules/p408-keepalive";
// #endif

function getBleKey() {
  // 只认绑定码里带的 bleKey；不再按 device 名推导——旧推导规律（p+hash("carNN|P408BLE")）是公开的，
  // 任一漏配 ble_key 的车等于没有密钥，蓝牙范围内任何人都能控车。
  const d = uni.getStorageSync("currentDev") || {};
  return d.bleKey ? String(d.bleKey) : "";
}

const WIND_KEY = { up: "wind_up_btn", mid: "wind_mid_btn", down: "wind_down_btn" };

const TEMP_STEPS = ["LO","16","17","18","19","20","20.5","21","21.5","22","22.5","23","23.5","24","24.5","25","25.5","26","27","28","29","30","HI"];

const HOME_THEME_IDS = ["obsidian", "graphite", "ember", "aurora", "violet"];

const FONT_OPTIONS = [
  { id: "system", name: "系统默认", family: '-apple-system, BlinkMacSystemFont, "PingFang SC", "Helvetica Neue", sans-serif' },
  { id: "xingkai", name: "行楷", family: '"P408XingKai", "STXingkai", "KaiTi", cursive' },
  { id: "caoshu", name: "草书", family: '"P408CaoShu", "STCaoshu", cursive' },
  { id: "comic", name: "漫画体", family: '"P408Comic", "Comic Sans MS", cursive' },
  { id: "hand", name: "手写体", family: '"P408Hand", "Segoe Print", cursive' }
];

const CTRL_ORDER_DEFAULT = ["lock", "unlock", "engine", "trunk"];
const CTRL_META = {
  lock: { name: "锁车", icon: "lock" },
  unlock: { name: "解锁", icon: "lock-open" },
  engine: { name: "启动/熄火", icon: "power" },
  trunk: { name: "后备箱", icon: "trunk" }
};
const CTRL_LAYOUT_KEY = "carCtrlLayout";
const VD_LAYOUT_KEY = "violetDesktopLayout";
const VD_ROW_RPX = 62;
const VD_COLS = 12;
const VD_CANVAS_W_RPX = 706;
const VD_MODULE_DEFAULT = {
  car: { x: 0, y: 0, w: 12, h: 7, z: 1 },
  st_engine: { x: 0, y: 7, w: 3, h: 1, z: 2 },
  st_lock: { x: 3, y: 7, w: 3, h: 1, z: 3 },
  st_update: { x: 6, y: 7, w: 4, h: 1, z: 4 },
  st_signal: { x: 10, y: 7, w: 2, h: 1, z: 5 },
  st_channel: { x: 0, y: 8, w: 2, h: 1, z: 6 },
  st_cloud: { x: 2, y: 8, w: 2, h: 1, z: 7 },
  st_voltage: { x: 4, y: 8, w: 3, h: 1, z: 8 },
  st_rpm: { x: 7, y: 8, w: 2, h: 1, z: 9 },
  st_door: { x: 9, y: 8, w: 3, h: 1, z: 10 },
  ct_lock: { x: 0, y: 9, w: 6, h: 3, z: 11 },
  ct_unlock: { x: 6, y: 9, w: 6, h: 3, z: 12 },
  ct_engine: { x: 0, y: 12, w: 6, h: 3, z: 13 },
  ct_trunk: { x: 6, y: 12, w: 6, h: 3, z: 14 },
  ac: { x: 0, y: 15, w: 12, h: 6, z: 15 },
  ft_ble: { x: 0, y: 21, w: 3, h: 2, z: 16 },
  ft_settings: { x: 3, y: 21, w: 3, h: 2, z: 17 },
  ft_stop: { x: 6, y: 21, w: 3, h: 2, z: 18 },
  ft_ac: { x: 9, y: 21, w: 3, h: 2, z: 19 }
};
const VD_MODULES = [
  { id: "car", kind: "car", capsule: false },
  { id: "st_engine", kind: "status", key: "engine", capsule: true },
  { id: "st_lock", kind: "status", key: "lock", capsule: true },
  { id: "st_update", kind: "status", key: "update", capsule: true },
  { id: "st_signal", kind: "status", key: "signal", capsule: true },
  { id: "st_channel", kind: "status", key: "channel", capsule: true },
  { id: "st_cloud", kind: "status", key: "cloud", capsule: true },
  { id: "st_voltage", kind: "status", key: "voltage", capsule: true },
  { id: "st_rpm", kind: "status", key: "rpm", capsule: true },
  { id: "st_door", kind: "status", key: "door", capsule: true },
  { id: "ct_lock", kind: "ctrl", key: "lock", capsule: true },
  { id: "ct_unlock", kind: "ctrl", key: "unlock", capsule: true },
  { id: "ct_engine", kind: "ctrl", key: "engine", capsule: true },
  { id: "ct_trunk", kind: "ctrl", key: "trunk", capsule: true },
  { id: "ac", kind: "ac", capsule: true },
  { id: "ft_ble", kind: "foot", key: "ble", capsule: true },
  { id: "ft_settings", kind: "foot", key: "settings", capsule: true },
  { id: "ft_stop", kind: "foot", key: "stop", capsule: true },
  { id: "ft_ac", kind: "foot", key: "ac", capsule: true }
];
const VD_MIN_H = {
  car: 5, st_engine: 1, st_lock: 1, st_update: 1, st_signal: 1, st_channel: 1, st_cloud: 1,
  st_voltage: 1, st_rpm: 1, st_door: 1, ct_lock: 2, ct_unlock: 2, ct_engine: 2, ct_trunk: 2,
  ac: 5, ft_ble: 1, ft_settings: 1, ft_stop: 1, ft_ac: 1
};
const VD_CTRL_IDS = { lock: "ct_lock", unlock: "ct_unlock", engine: "ct_engine", trunk: "ct_trunk" };
const APP_BG_KEY = "appBgImage";
const OLD_VD_BG_KEY = "violetBgImage";
const VD_CTRL_KEY = "violetCtrlLayout";
const VD_CTRL_DEFAULT = { order: ["lock", "unlock", "engine", "trunk"], cols: 2, size: "std", iconOnly: false };

const IDLE_DISCONNECT_MS = 10 * 60 * 1000;
const AWAY_MQTT_DISCONNECT_MS = 5 * 60 * 1000;

export default {
  data() {
    return {
      pageVisible: false,
      bound: false,
      claimPending: false,
      claimRetryTimer: null,
      shareRevokeTimer: null,
      ownerLegacyWarned: false,
      cloudConnected: false,
      cloudConnecting: false,
      cloudRetryGraceTimer: null,
      cloudReconnectNowTimer: null,
      hiddenAt: 0,
      mqttAwayTimer: null,
      widgetSyncTimer: null,
      keepBleForSettings: false,
      pausedForSettings: false,
      onBleSubPage: false,
      connected4g: false,
      signalBars: 0,
      signalCsq: null,
      signalRssi: null,
      onlineKnown: false,
      cloudAsleep: false,
      idleTimer: null,
      tempTarget: null,
      tempTargetTimer: null,
      acStepLast: 0,
      acCatLast: { temp: 0, fan: 0, wind: 0, auto: 0 },
      tempOpt: null,
      tempOptTs: 0,
      tempOptTimer: null,
      fanOpt: null,
      fanOptTs: 0,
      fanOptTimer: null,

      unlockFlashActive: false,
      lockFlashActive: false,
      engineFlashActive: false,
      trunkFlashActive: false,

      lockInFlight: false,
      unlockInFlight: false,
      engineInFlight: false,
      trunkInFlight: false,
      lockCooldown: 0,
      unlockCooldown: 0,
      engineCooldown: 0,
      trunkCooldown: 0,
      lockCooldownUntil: 0,
      unlockCooldownUntil: 0,
      engineCooldownUntil: 0,
      trunkCooldownUntil: 0,
      lockHitActive: false,
      unlockHitActive: false,
      engineHitActive: false,
      trunkHitActive: false,
      btnHitTimers: {},
      btnCooldownTimer: null,
      passiveEntryOn: false,
      passiveArmed: false,
      bgNativeOwned: false,
      passiveBackgroundOn: false,
      iosBgTaskId: null,
      iosBgApp: null,
      iosSilentPlayer: null,
      iosSilentTimer: null,
      bgWakeLock: null,
      passiveUnlocked: false,
      passiveUnlockPending: false,
      manualUnlockHoldUntil: 0,
      unlockStatusIgnoreUntil: 0,
      passiveBusy: false,
      passiveLockTimer: null,
      passiveLeavePending: false,
      passiveLeaveAt: 0,
      passiveLeaveRetryTimer: null,
      passivePendingOffLockSent: false,
      passivePendingOffLockSending: false,
      passivePendingOffLockAcked: false,
      passivePendingAckTimer: null,
      passivePendingCancelAfterSend: false,
      passiveWasNear: false,
      passiveLastUnlockTs: 0,
      passiveAutoRetry: true,
      passiveConnectTrigger: false,
      passiveUnlockFailed: false,
      passiveUnlockRssi: -65,
      lastSyncReqTs: 0,
      passiveNearCount: 0,
      passiveWeakCount: 0,
      passiveWeakSince: 0,
      passiveNearConfirm: 0,
      passiveLastRssi: null,
      passiveLastRssiTs: 0,
      bleRssi: null,
      bleRssiFiltered: null,
      rssiTimer: null,
      rssiMonitoring: false,
      rssiPolling: false,
      rssiFailCount: 0,
      rssiUnsupported: false,

      themeVars: "",

      themeId: "obsidian",
      themePanelVisible: false,
      appFontId: "system",
      fontOptions: FONT_OPTIONS,

      ctrlOrder: ["lock", "unlock", "engine", "trunk"],
      ctrlCols: 2,
      ctrlSize: "std",
      ctrlIconOnly: false,
      ctrlLayoutVisible: false,

      vdEditing: false,
      vdLayout: JSON.parse(JSON.stringify(VD_MODULE_DEFAULT)),
      vdGesture: null,
      vdDragId: "",
      vdCtrl: JSON.parse(JSON.stringify(VD_CTRL_DEFAULT)),
      vdBgImage: "",

      brandName: "标致 408",

      carImg: "/static/car_408.png",
      customCarImg: false,
      carRunning: false,
      carRpm: null,

      acReady: true,
      engineStarting: false,
      engineStartingTimer: null,
      startFailTimer: null,
      startFailed: false,
      carLock: null,
      doorOpen: null,
      stateUpdatedAt: 0,
      stateAgeNow: 0,
      stateAgeTimer: null,
      doorLf: null,
      doorRf: null,
      doorLr: null,
      doorRr: null,
      trunkOpen: null,
      huBooting: false,
      huBootTimer: null,

      windMask: 0,
      acSheetVisible: false,
      autoFlash: 0,
      autoLast: 0,
      acCmdInFlight: false,
      acPending: {},

      bleCtrlOn: false,
      carCtrl: {
        ac: {
          tempStr: "",
          carVoltage: null,
          acPower: false,
          acCompressor: false,
          fanLevel: 0
        }
      },
      autoStopMin: 0,
      autoAcMin: 0,
      autoStopCanceled: false,
      autoAcCanceled: false,
      autoTimeVisible: false,
      autoTimeKind: "stop",
      autoTimePick: 15,
      autoTimeItems: [],
      autoTimeMin: 1,
      autoTimeHint: "上下滑动滚轮选择 1～60 分钟",
      autoTimeScrollTop: 0,
      autoTimeInFlight: false,
      bleConnected: false,
      bleDeviceId: "",
      bleServiceId: "",
      bleWriteCharId: "",
      // 透传模块的写特征有时只支持「无响应写」；此时强制用 write 会直接失败，
      // 表现为蓝牙永远发不出去（无 4G 时彻底失去兜底），因此按特征属性决定写入方式
      bleWriteNoRespOnly: false,
      blePaired: false,
      bleNotifyBound: false,
      bleAutoScanning: false,
      bleAutoScanFound: [],
      bleAutoFoundBound: false,
      bleReconnecting: false,
      bleReconnectTimer: null,
      bleReconnectScanTimer: null,
      bleTextBuf: "",
      bleAuthTimer: null,
      bleAuthWatchTimer: null,
      bleAuthFailCount: 0,
      heartbeatTimer: null,

      confirmVisible: false,
      confirmContent: "",
      confirmCallback: null,
    };
  },
  computed: {

    lockBtnBusy() { return this.lockInFlight || this.lockCooldown > 0 || this.lockHitActive; },
    unlockBtnBusy() { return this.unlockInFlight || this.unlockCooldown > 0 || this.unlockHitActive; },
    trunkBtnBusy() { return this.trunkInFlight || this.trunkCooldown > 0 || this.trunkHitActive; },
    doorActionInProgress() {
      return this.lockInFlight || this.unlockInFlight || this.trunkInFlight ||
        this.lockCooldown > 0 || this.unlockCooldown > 0 || this.trunkCooldown > 0;
    },
    doorGroupBusy() {
      return this.doorActionInProgress || this.lockHitActive || this.unlockHitActive || this.trunkHitActive;
    },

    acTempDisplay() {
      const s = this.carCtrl.ac.tempStr;
      if (s === "LO" || s === "HI") return s;
      return s || "--";
    },
    acTempUnit() {
      const s = this.carCtrl.ac.tempStr;
      if (!s || s === "LO" || s === "HI") return "";
      return "℃";
    },

    fanLevelText() {
      const lv = this.fanOptDisplay;
      if (lv >= 10 && lv <= 13) return "AUTO";
      if (lv >= 1 && lv <= 8) return String(lv);
      return "–";
    },

    fanOptDisplay() {
      if (this.fanOpt != null && Date.now() - this.fanOptTs < 2500) return this.fanOpt;
      return this.carCtrl.ac.fanLevel;
    },

    autoActive() {
      const lv = this.carCtrl.ac.fanLevel;
      return lv >= 10 && lv <= 13;
    },

    windOn() {
      return { up: (this.windMask & 1) !== 0, mid: (this.windMask & 2) !== 0, down: (this.windMask & 4) !== 0 };
    },

    windText() {
      const m = { up: "上", mid: "中", down: "下" };
      const on = ["up", "mid", "down"].filter((k) => this.windOn[k]).map((k) => m[k]);
      return on.length ? on.join("/") : "--";
    },
    tempDisplay() {

      if (this.tempOpt && Date.now() - this.tempOptTs < 2500) return this.tempOpt;
      return this.acTempDisplay;
    },
    tempUnit() {
      return this.acTempUnit;
    },

    voltageDisplay() {
      const v = this.carCtrl.ac.carVoltage;
      return v != null ? v + "V" : "--";
    },

    rpmDisplay() {
      return this.carRpm != null ? String(this.carRpm) + "rpm" : "--";
    },

    voltageNormal() {
      const v = this.carCtrl.ac.carVoltage;
      return v != null && v > 11.5;
    },

    lockText() {
      if (this.carLock === null) return "--";
      return this.carLock ? "已锁" : "未锁";
    },

    stateUpdateText() {
      if (!this.stateUpdatedAt) return "等待更新";
      const now = this.stateAgeNow || Date.now();
      const diff = Math.max(0, now - this.stateUpdatedAt);
      if (diff < 10000) return "刚刚更新";
      if (diff < 60000) return Math.floor(diff / 1000) + "秒前更新";
      if (diff < 3600000) return Math.floor(diff / 60000) + "分钟前更新";
      const d = new Date(this.stateUpdatedAt);
      const pad = (n) => (n < 10 ? "0" + n : "" + n);
      const hm = pad(d.getHours()) + ":" + pad(d.getMinutes());
      const today = new Date(now);
      if (d.toDateString() === today.toDateString()) return hm + " 更新";
      return (d.getMonth() + 1) + "/" + d.getDate() + " " + hm + " 更新";
    },

    doorText() {
      // 直接列出门名，不带「门未关」后缀，节省状态位宽度
      const open = [];
      if (this.doorLf === true) open.push("左前");
      if (this.doorLr === true) open.push("左后");
      if (this.trunkOpen === true) open.push("后备箱");
      if (this.doorRf === true) open.push("右前");
      if (this.doorRr === true) open.push("右后");
      if (open.length) return open.join("、");
      const anyDoorKnown = this.doorOpen !== null || this.doorLf !== null || this.doorRf !== null || this.doorLr !== null || this.doorRr !== null;
      if (!anyDoorKnown) return "--";
      // 只有聚合值、没有分门位置时给中性提示，不猜是哪一扇门
      if (this.doorOpen === true) return "未关";
      return "关";
    },

    doorAlert() {
      return this.doorOpen === true || this.doorLf === true || this.doorRf === true || this.doorLr === true || this.doorRr === true || this.trunkOpen === true;
    },

    tempCtrlEnabled() {
      return this.carRunning && this.acReady;
    },

    acCtrlEnabled() {
      return this.carRunning && this.acReady;
    },
    displaySignalBars() {
      if (!this.connected4g) return 0;
      return Math.max(0, Math.min(5, Number(this.signalBars) || 0));
    },
    cloud4gReady() {
      return this.cloudConnected && this.connected4g;
    },
    bleFallbackReady() {
      return this.bleCtrlOn && this.bleConnected && this.blePaired;
    },
    channelText() {
      if (this.cloud4gReady) return "4G";
      if (this.bleFallbackReady) return "蓝牙";
      return "离线";
    },
    channelReady() {
      return this.cloud4gReady || this.bleFallbackReady;
    },
    appStyle() {
      const f = FONT_OPTIONS.find((x) => x.id === this.appFontId) || FONT_OPTIONS[0];
      return this.themeVars + "--font-family:" + f.family + ";";
    },
    colorThemes() {
      return THEMES.filter((t) => HOME_THEME_IDS.indexOf(t.id) >= 0);
    },
    ctrlOrderItems() {
      return this.ctrlOrder.map((k) => ({ key: k, ...CTRL_META[k] })).filter((x) => x.name);
    },
    vdModules() { return VD_MODULES; },
    vdCloudText() {
      if (!this.bound) return "云";
      if (this.cloudConnected) return "云";
      if (this.cloudAsleep) return "已休眠";
      if (this.claimPending) return "绑定中";
      if (this.cloudConnecting) return "连接中";
      if (this.bleFallbackReady) return "蓝牙";
      return "离线";
    },
    vdControlItems() {
      const map = {};
      this.controlItems.forEach((it) => { map[it.key] = it; });
      return this.vdCtrl.order.map((k) => map[k]).filter(Boolean);
    },
    vdCanvasStyle() {
      let maxRow = 24;
      VD_MODULES.forEach((m) => {
        if (!this.vdEditing && m.capsule && this.vdIsHidden(m.id)) return;
        const L = this.vdLayout[m.id] || VD_MODULE_DEFAULT[m.id];
        maxRow = Math.max(maxRow, (L.y || 0) + (L.h || 0) + 2);
      });
      return { height: (maxRow * VD_ROW_RPX) + "rpx" };
    },
    controlItems() {
      const map = {
        lock: {
          key: "lock", cls: "g-lock", icon: CTRL_META.lock.icon,
          label: this.lockInFlight ? "执行中…" : "锁车",
          inflight: this.lockInFlight, cooling: this.lockCooldown > 0, hit: this.lockHitActive,
          flash: this.lockFlashActive, interlock: this.doorGroupBusy && !this.lockBtnBusy
        },
        unlock: {
          key: "unlock", cls: "g-unlock", icon: CTRL_META.unlock.icon,
          label: this.unlockInFlight ? "执行中…" : "解锁",
          inflight: this.unlockInFlight, cooling: this.unlockCooldown > 0, hit: this.unlockHitActive,
          flash: this.unlockFlashActive, interlock: this.doorGroupBusy && !this.unlockBtnBusy
        },
        engine: {
          key: "engine", cls: "g-engine", icon: CTRL_META.engine.icon,
          label: this.engineInFlight ? "执行中…" : (this.carRunning ? "远程熄火" : "远程启动"),
          inflight: this.engineInFlight, cooling: this.engineCooldown > 0, hit: this.engineHitActive,
          flash: this.engineFlashActive, interlock: false
        },
        trunk: {
          key: "trunk", cls: "g-trunk", icon: CTRL_META.trunk.icon,
          label: this.trunkInFlight ? "执行中…" : "后备箱",
          inflight: this.trunkInFlight, cooling: this.trunkCooldown > 0, hit: this.trunkHitActive,
          flash: this.trunkFlashActive, interlock: this.doorGroupBusy && !this.trunkBtnBusy
        }
      };
      return this.ctrlOrder.map((k) => map[k]).filter(Boolean);
    }
  },
  onLoad() {
    this.loadSettings();
    this.loadCtrlLayout();
    this.loadVdLayout();
    this.loadVdCtrlLayout();

    // #ifdef APP-PLUS
    uni.onBLEConnectionStateChange((res) => {
      // 蓝牙管理页自己管理连接/扫描，首页不得在后台抢先重连或触发无感逻辑
      if (this.bgNativeOwned || this.onBleSubPage) return;
      if (res.deviceId === this.bleDeviceId && !res.connected) {

        this.bleConnected = false;
        this.blePaired = false;
        const passiveLock = this.passiveEntryOn && this.passiveArmed;
        const hadNear = this.passiveWasNear || this.passiveUnlocked;
        this.passiveArmed = false;
        this.passiveUnlockFailed = false;
        this.stopRssiMonitor();
        this.bleRssi = null;
        this.bleRssiFiltered = null;
        this.rssiFailCount = 0;
        if (passiveLock && hadNear) {
          // 蓝牙断开不直接锁车：车辆运行中（如手机改连车机）不锁；只有之前已靠近且断开前 RSSI 已确认在远处才延时锁车
          clearTimeout(this.passiveLockTimer);
          this.passiveLockTimer = null;
          const last = this.passiveLastRssi;
          const fresh = this.passiveLastRssiTs && (Date.now() - this.passiveLastRssiTs < 10000);
          // 断开锁车必须有本次连接内、10 秒内的真实弱信号证据；取不到 RSSI 时宁可不锁，避免手机改连车机被误锁
          const leftEvidence = !this.rssiUnsupported && fresh && last != null && last <= this.passiveUnlockRssi - 8;
          if (leftEvidence) {
            if (this.carLock === true) {
              this.passiveUnlocked = false;
              this.passiveWasNear = false;
            } else {
              // 4 秒重连确认后统一发 lock_after_stop，不再按 carRunning 分叉
              this.passiveLockTimer = setTimeout(() => {
                this.passiveLockTimer = null;
                if (this.bleConnected || !this.passiveEntryOn || this.carLock === true) return;
                this.passiveWasNear = true;
                this.requestPassiveOffLock();
              }, 4000);
            }
          }
        }
        // 清掉上一轮的 RSSI，防止下次断开时拿旧数据误判已经远离
        this.passiveLastRssi = null;
        this.passiveLastRssiTs = 0;
        this.bleRssiFiltered = null;

        this.bleServiceId = "";
        this.bleWriteCharId = "";
        this.stopHeartbeat();

        if (!this.pageVisible) {
          if (this.needBleLink()) this.autoReconnectBle();
          return;
        }

        if (this.needBleLink()) {
          uni.showToast({ title: "蓝牙已断开，自动重连中", icon: "none" });
          this.autoReconnectBle();
        } else if (!passiveLock) {
          uni.showToast({ title: "蓝牙已断开，当前使用4G", icon: "none" });
        }
      }
    });
    // #endif

    // App.vue 的 onHide/onShow 统一广播，保证从设置页等子页面切后台也能正常交接原生保活
    this._p408AppHide = () => {
      if (typeof this.handleAppHide === "function") this.handleAppHide();
    };
    this._p408AppShow = () => {
      if (typeof this.handleAppShow === "function") this.handleAppShow();
    };
    uni.$on("p408-app-hide", this._p408AppHide);
    uni.$on("p408-app-show", this._p408AppShow);
  },
  onShow() {
    this.pageVisible = true;
    this.startStateAgeTimer();
    clearTimeout(this.reclaimBleTimer);
    this.reclaimBleTimer = null;
    this.clearMqttAwayTimer();
    const fromBlePage = this.onBleSubPage;
    this.keepBleForSettings = false;
    this.pausedForSettings = false;
    this.onBleSubPage = false;
    if (fromBlePage) {
      // 从蓝牙管理页返回：丢弃首页旧连接状态，按当前系统连接重新取服务并认证
      clearTimeout(this.bleAuthWatchTimer);
      clearTimeout(this.bleAuthTimer);
      this.bleConnected = false;
      this.blePaired = false;
      this.bleServiceId = "";
      this.bleWriteCharId = "";
      this.stopHeartbeat();
      this.stopRssiMonitor();
      this.stopReconnect();
    }

    const themeId = uni.getStorageSync("appTheme");
    this.themeId = themeId || "obsidian";
    this.themeVars = themeStyle(this.themeId);
    const fontId = uni.getStorageSync("appFont") || "system";
    this.appFontId = FONT_OPTIONS.some((f) => f.id === fontId) ? fontId : "system";
    this.brandName = uni.getStorageSync("brandName") || "标致 408";

    const carImgPath = uni.getStorageSync("carImagePath");
    this.customCarImg = !!(carImgPath && carImgPath !== "");
    this.carImg = this.customCarImg ? carImgPath : "/static/car_408.png";
    this.vdBgImage = uni.getStorageSync(APP_BG_KEY) || uni.getStorageSync(OLD_VD_BG_KEY) || "";

    const cd0 = uni.getStorageSync("currentDev");
    if (cd0 && cd0.dev && !cd0.ownerToken) {
      clearBindingStorage();
      uni.showToast({ title: "绑定已升级，请重新扫码绑定", icon: "none" });
    }
    this.bound = !!this.getCloudParams();
    this.cloudAsleep = false;
    const hiddenMs = this.hiddenAt ? (Date.now() - this.hiddenAt) : 0;
    this.hiddenAt = 0;
    if (this.bound && mqttIsConnected() && hiddenMs < AWAY_MQTT_DISCONNECT_MS) {
      // 只是短时间切到设置页等子页面或切后台（5 分钟内）：保持现有 4G 连接不断开
      clearTimeout(this.cloudRetryGraceTimer);
      this.cloudRetryGraceTimer = null;
      this.cloudConnecting = false;
      this.cloudConnected = true;
      this.requestSyncThrottled();
    } else {
      // 超过 5 分钟，或后台期间连接已被系统断开：先结束旧 client 再立即重建，
      // 不依赖 mqtt.js 的 5 秒自动重连周期（避免回前台后显示“连接中…”过久）
      this.stopCloud();
      this.startCloud();
    }
    this.scheduleIdleTimer();
    // 设置页关闭共享时若临时连接失败会留下 shareRevokePending，回到首页且连接正常时立即补发撤回
    if (this.cloudConnected && this.connected4g) this.maybeSendShareRevoke();

    this.loadSettings();
    const bgKeep = this.passiveEntryOn && this.passiveBackgroundOn;
    // #ifdef APP-PLUS
    try {
      appendP408BgLog("onShow bgKeep=" + (bgKeep ? "1" : "0") + " bgActive=" + (isP408BgActive() ? "1" : "0") + " keepRunning=" + (isP408KeepAliveRunning() ? "1" : "0") + " autoId=" + (uni.getStorageSync("bleAutoDeviceId") || ""));
    } catch (eLog) {}
    // #endif
    let hadNativeBg = this.bgNativeOwned;
    // #ifdef APP-PLUS
    try {
      if (bgKeep && isP408BgActive()) hadNativeBg = true;
      const nst = getP408BgState();
      if (bgKeep && nst) {
        const p = nst.split(",");
        if (p.length >= 2 && (p[0] === "1" || p[1] === "1")) hadNativeBg = true;
      }
    } catch (e) {}
    // #endif
    if (hadNativeBg) {
      // 从原生后台服务收回 BLE：先同步它在后台得到的锁车/RSSI 状态，再关闭原生 GATT 交回 uni 蓝牙
      this.consumeNativeBgState();
      // #ifdef APP-PLUS
      try { stopP408BgPassive(false, true); } catch (e) {}
      // #endif
      this.bgNativeOwned = false;
      this.bleConnected = false;
      this.blePaired = false;
      this.bleServiceId = "";
      this.bleWriteCharId = "";
      this.stopRssiMonitor();
      this.stopHeartbeat();
      setTimeout(() => {
        if (this.pageVisible && !this.bgNativeOwned) this.ensureBleConnection();
      }, 1600);
    } else {
      this.ensureBleConnection();
    }
    if (!this.needBleLink()) {
      // 蓝牙控车和无感入车都已关闭：停止蓝牙重连/心跳/RSSI，4G 通道不受影响
      this.stopReconnect();
      this.stopHeartbeat();
      this.stopRssiMonitor();
      this.passiveArmed = false;
    }
    // 安卓前台服务必须在 APP 仍处于前台时启动；Android 12+ 不允许等到 onHide 再从后台启动前台服务
    this.setBackgroundWakeLock(bgKeep);
    this.endIosBackgroundGrace();
    if (this.passiveEntryOn && this.bleConnected && this.blePaired) {
      this.passiveArmed = true;
      // 车辆已知解锁或上一轮已解锁时，不因重新打开 APP/重连蓝牙再次下发解锁
      if (this.carLock === false) this.passiveUnlocked = true;
      else if (this.carLock === true && !this.passiveWasNear) this.passiveUnlocked = false;
      this.passiveUnlockFailed = false;
      this.passiveUnlockPending = false;
      clearTimeout(this.passiveUnlockTimer);
      this.passiveUnlockTimer = null;
      this.passiveNearCount = 0;
      this.passiveWeakCount = 0;
      clearTimeout(this.passiveLockTimer);
      this.passiveLockTimer = null;
      this.clearPassiveLeaveRetry();
      this.startRssiMonitor();
      this.startHeartbeat();
    }
    this.syncWidgetState(true);
    this.consumeWidgetAction();
  },
  handleAppHide() {
    // App 级切后台兜底：用户停在设置页/其他子页面时首页 onHide 不会再次触发，必须在这里完成蓝牙交接
    if (this.onBleSubPage) return;
    // 设置页可能刚修改过无感/后台保活/距离阈值，切后台前重新读取，避免用首页旧缓存判断
    this.loadSettings();
    const bgKeep = this.passiveEntryOn && this.passiveBackgroundOn;
    if (!bgKeep || this.bgNativeOwned) return;
    let isAndroid = false;
    // #ifdef APP-PLUS
    try { isAndroid = uni.getSystemInfoSync().platform === "android"; } catch (e) {}
    // #endif
    if (!isAndroid) return;
    this.pageVisible = false;
    if (!this.hiddenAt) this.hiddenAt = Date.now();
    this.scheduleMqttAwayDisconnect();
    clearTimeout(this.idleTimer);
    this.idleTimer = null;
    this.handoffToNativeBg();
    this.setBackgroundWakeLock(true);
  },
  handleAppShow() {
    // 从设置页切后台再回前台时，首页 onShow 不会触发；这里把蓝牙从原生服务交还给 JS，保证距离标定继续刷新
    if (this.pageVisible || !this.pausedForSettings || !this.bgNativeOwned) return;
    this.loadSettings();
    this.consumeNativeBgState();
    // #ifdef APP-PLUS
    try { stopP408BgPassive(false, true); } catch (e) {}
    // #endif
    if (this.passiveEntryOn && this.passiveBackgroundOn) this.setBackgroundWakeLock(true);
    this.bgNativeOwned = false;
    clearTimeout(this.reclaimBleTimer);
    this.reclaimBleTimer = setTimeout(() => {
      this.reclaimBleTimer = null;
      if (this.pausedForSettings && this.needBleLink()) {
        this.autoReconnectBle();
      }
    }, 800);
  },
  onHide() {
    this.pageVisible = false;
    this.stopStateAgeTimer();
    this.hiddenAt = Date.now();
    // iOS 后台无感保活期间保持 4G MQTT，离开/熄火后的云端兜底指令才能继续发出
    if (!(this.passiveEntryOn && this.passiveBackgroundOn && this.isIosPlatform())) {
      this.scheduleMqttAwayDisconnect();
    }

    clearTimeout(this.tempTargetTimer);
    this.tempTarget = null;

    const bgKeep = this.passiveEntryOn && this.passiveBackgroundOn;
    const keepForSettings = this.keepBleForSettings && this.bleConnected && this.blePaired;
    const forBlePage = this.onBleSubPage;
    this.keepBleForSettings = false;
    if (forBlePage) {
      // 进入蓝牙管理页：暂停首页无感/心跳/RSSI，不把 GATT 交接给原生服务，避免与蓝牙页扫描/连接/认证抢同一个设备
      clearTimeout(this.idleTimer);
      this.idleTimer = null;
      clearTimeout(this.bleAuthWatchTimer);
      clearTimeout(this.bleAuthTimer);
      this.passiveArmed = false;
      this.stopReconnect();
      this.stopHeartbeat();
      this.stopRssiMonitor();
      this.endIosBackgroundGrace();
    } else if (keepForSettings) {
      // 进入设置页查看距离标定：无论后台保活是否开启，都继续刷新真实 RSSI/心跳，但暂停无感开关锁触发
      clearTimeout(this.idleTimer);
      this.idleTimer = null;
      this.passiveArmed = false;
      this.startRssiMonitor();
      this.startHeartbeat();
    } else if (bgKeep) {
      // 后台无感保活：Android 交给原生前台服务做 BLE/RSSI，不再依赖页面 JS 定时器
      clearTimeout(this.idleTimer);
      this.idleTimer = null;
      let isAndroid = false;
      // #ifdef APP-PLUS
      try { isAndroid = uni.getSystemInfoSync().platform === "android"; } catch (e) {}
      // #endif
      if (isAndroid) {
        this.handoffToNativeBg();
      } else if (this.needBleLink()) {
        if (!this.bleConnected) this.autoReconnectBle();
        if (this.bleConnected && this.blePaired) {
          this.passiveArmed = true;
          this.startRssiMonitor();
        }
        this.startHeartbeat();
        this.startIosBackgroundGrace();
      }
      this.setBackgroundWakeLock(true);
    } else {
      clearTimeout(this.idleTimer);
      this.idleTimer = null;
      // 只停止后台蓝牙无感逻辑；4G MQTT 不因切后台/导航到子页面而断开
      this.stopReconnect();
      this.stopHeartbeat();
      this.stopRssiMonitor();
      this.passiveArmed = false;
      this.endIosBackgroundGrace();
      // #ifdef APP-PLUS
      try {
        if (uni.getSystemInfoSync().platform === "android") stopP408BgPassive(false);
      } catch (e) {}
      // #endif
      this.setBackgroundWakeLock(false);
    }
  },
  onUnload() {
    if (this._p408AppHide) uni.$off("p408-app-hide", this._p408AppHide);
    if (this._p408AppShow) uni.$off("p408-app-show", this._p408AppShow);
    this._p408AppHide = null;
    this._p408AppShow = null;
    clearTimeout(this.reclaimBleTimer);
    this.reclaimBleTimer = null;
    this.endIosBackgroundGrace();
    this.clearMqttAwayTimer();
    const keepBg = this.passiveEntryOn && this.passiveBackgroundOn;
    if (keepBg) {
      // 页面销毁/从多任务划掉时，保持原生后台无感服务继续工作
      this.handoffToNativeBg();
      this.setBackgroundWakeLock(true);
    } else {
      this.setBackgroundWakeLock(false);
      if (this.bleDeviceId) {
        uni.closeBLEConnection({ deviceId: this.bleDeviceId });
      }
      uni.closeBluetoothAdapter();
    }
    clearTimeout(this.idleTimer);
    this.idleTimer = null;
    clearTimeout(this.huBootTimer);
    clearTimeout(this.tempTargetTimer);
    this.stopCloud();
    this.syncWidgetState(true);
    this.stopStateAgeTimer();
    this.stopHeartbeat();
    this.stopReconnect();
    this.stopRssiMonitor();
    clearTimeout(this.passiveLockTimer);
    this.passiveLockTimer = null;
    this.clearPassiveLeaveRetry();
    if (this.btnCooldownTimer) {
      clearInterval(this.btnCooldownTimer);
      this.btnCooldownTimer = null;
    }
    Object.keys(this.btnHitTimers || {}).forEach((k) => clearTimeout(this.btnHitTimers[k]));
  },
  methods: {

    startStateAgeTimer() {
      this.stateAgeNow = Date.now();
      if (this.stateAgeTimer) return;
      this.stateAgeTimer = setInterval(() => {
        this.stateAgeNow = Date.now();
      }, 1000);
    },

    stopStateAgeTimer() {
      if (this.stateAgeTimer) {
        clearInterval(this.stateAgeTimer);
        this.stateAgeTimer = null;
      }
    },

    touchStateUpdated() {
      const now = Date.now();
      this.stateUpdatedAt = now;
      this.stateAgeNow = now;
    },

    getCloudParams() {
      const p = uni.getStorageSync("currentDev");
      if (!p || !p.host || !p.dev || !p.appUser || !p.ownerToken) return null;
      return p;
    },

    startCloud() {
      if (this.cloudConnecting) return;
      const params = this.getCloudParams();
      if (!params) {

        this.bound = false;
        this.cloudConnected = false;
        this.cloudConnecting = false;
        this.connected4g = false;
        return;
      }
      this.bound = true;
      this.claimPending = !!params.claimPending;
      this.cloudAsleep = false;
      clearTimeout(this.cloudRetryGraceTimer);
      this.cloudRetryGraceTimer = null;
      this.cloudConnecting = true;
      this.cloudConnected = false;
      this.connected4g = false;
      this.onlineKnown = false;
      // 首次连接失败时 mqtt 库不会触发 onDisconnect（此前从未 connected），8 秒后主动结束“连接中”状态，
      // 避免断网/凭证错误时首页一直停留在“连接中…”；mqtt 库仍会后台自动重连，连上后 onConnect 会恢复
      this.cloudRetryGraceTimer = setTimeout(() => {
        this.cloudRetryGraceTimer = null;
        if (!this.cloudConnected && this.pageVisible && this.bound) {
          this.cloudConnecting = false;
          this.syncWidgetState(true);
        }
      }, 8000);
      const ret = mqttConnect(params, {
        onConnect: () => {
          clearTimeout(this.cloudRetryGraceTimer);
          this.cloudRetryGraceTimer = null;
          clearTimeout(this.cloudReconnectNowTimer);
          this.cloudReconnectNowTimer = null;
          this.cloudConnecting = false;
          this.cloudConnected = true;
          console.log("[MQTT] connected", params.dev);
          this.syncWidgetState(true);

          if (this.claimPending) this.sendOwnerClaim();
          if (this.connected4g) this.requestSyncThrottled();
        },
        onDisconnect: () => {
          const wasConnected = this.cloudConnected;
          this.cloudConnected = false;
          this.onlineKnown = false;
          this.connected4g = false;
          // 前台意外断线时 mqtt.js 会自动重连：先显示“连接中…”，8 秒仍未恢复再显示网络异常
          if (wasConnected && this.pageVisible && this.bound) {
            this.cloudConnecting = true;
            clearTimeout(this.cloudRetryGraceTimer);
            this.cloudRetryGraceTimer = setTimeout(() => {
              this.cloudRetryGraceTimer = null;
              if (!this.cloudConnected) {
                this.cloudConnecting = false;
                this.syncWidgetState(true);
              }
            }, 8000);
            // 前台断线后立即重连，不等 mqtt.js 默认的 5 秒 reconnectPeriod
            this.scheduleCloudReconnectNow();
          } else {
            this.cloudConnecting = false;
          }
          this.syncWidgetState(true);
        },
        onStatus: (attrs) => {
          this.applyStateJson(attrs);
        },
        onOnline: (on) => {
          this.onlineKnown = true;
          this.connected4g = !!on;
          this.syncWidgetState(true);

          if (on && this.claimPending && this.cloudConnected) this.sendOwnerClaim();
          if (on) this.requestSyncThrottled();

          if (on) this.maybeSendShareRevoke();
        },
        onAck: (ack) => {
          console.log("[MQTT] ack", ack && ack.id, ack && ack.code);
          const code = ack ? Number(ack.code) : 0;
          if (code === 403 && !this.claimPending) {

            this.handleKicked();
            return;
          }
          // 409/410/411：固件明确拒绝了启动请求（正在启动确认/已在运行/设备忙）。
          // 必须在这里立刻清掉「启动中」，否则界面会空转 30 秒，而继电器根本没动作。
          if (code === 409 || code === 410 || code === 411) {
            this.engineStarting = false;
            this.startFailed = false;
            clearTimeout(this.engineStartingTimer);
            clearTimeout(this.startFailTimer);
            this.syncWidgetState(true);
            uni.showToast({
              title: code === 409
                ? "上次启动仍在确认中，请 30 秒后再试"
                : (code === 410 ? "车辆已判定在运行，无需启动" : "设备正忙，请稍后再试"),
              icon: "none"
            });
            this.requestSync();
          }
        },
        onKicked: () => {
          this.handleKicked();
        }
      });
      if (!ret) {
        clearTimeout(this.cloudRetryGraceTimer);
        this.cloudRetryGraceTimer = null;
        this.cloudConnecting = false;
      }
      this.scheduleIdleTimer();
    },
    scheduleMqttAwayDisconnect() {
      this.clearMqttAwayTimer();
      if (!this.cloudConnected && !this.cloudConnecting) return;
      this.mqttAwayTimer = setTimeout(() => {
        this.mqttAwayTimer = null;
        if (this.pageVisible) return;
        console.log("[MQTT] 离开首页/切后台超过5分钟，断开连接");
        this.stopCloud();
      }, AWAY_MQTT_DISCONNECT_MS);
    },
    clearMqttAwayTimer() {
      if (this.mqttAwayTimer) {
        clearTimeout(this.mqttAwayTimer);
        this.mqttAwayTimer = null;
      }
    },
    scheduleCloudReconnectNow() {
      if (this.cloudReconnectNowTimer) return;
      this.cloudReconnectNowTimer = setTimeout(() => {
        this.cloudReconnectNowTimer = null;
        if (!this.pageVisible || !this.bound || this.cloudConnected) return;
        if (!this.cloudConnecting || this.claimPending) return;
        if (mqttReconnectNow()) {
          console.log("[MQTT] immediate reconnect");
        } else {
          this.cloudConnecting = false;
          this.startCloud();
        }
      }, 20);
    },
    stopCloud() {
      this.clearMqttAwayTimer();
      clearTimeout(this.cloudRetryGraceTimer);
      this.cloudRetryGraceTimer = null;
      clearTimeout(this.cloudReconnectNowTimer);
      this.cloudReconnectNowTimer = null;
      clearTimeout(this.idleTimer);
      this.idleTimer = null;
      clearTimeout(this.claimRetryTimer);
      this.claimRetryTimer = null;
      clearTimeout(this.shareRevokeTimer);
      this.shareRevokeTimer = null;
      try { mqttDisconnect(); } catch (e) {   }
      this.cloudConnecting = false;
      this.cloudConnected = false;
      this.onlineKnown = false;
      this.connected4g = false;
      this.syncWidgetState(true);
    },

    syncWidgetState(immediate) {
      // #ifdef APP-PLUS
      try {
        if (uni.getSystemInfoSync().platform !== "android") return;
        if (immediate) {
          if (this.widgetSyncTimer) {
            clearTimeout(this.widgetSyncTimer);
            this.widgetSyncTimer = null;
          }
          this.writeWidgetStateNow();
          return;
        }
        if (this.widgetSyncTimer) return;
        this.widgetSyncTimer = setTimeout(() => {
          this.widgetSyncTimer = null;
          this.writeWidgetStateNow();
        }, 150);
      } catch (e) {}
      // #endif
    },

    writeWidgetStateNow() {
      // #ifdef APP-PLUS
      try {
        if (uni.getSystemInfoSync().platform !== "android") return;
        const params = this.getCloudParams();
        const bound = !!params;
        const claim = !!(params && params.claimPending);
        let nativeBleReady = false;
        if (this.bgNativeOwned) {
          try {
            const nst = getP408BgState();
            if (nst) {
              const np = nst.split(",");
              if (np.length >= 2 && np[0] === "1" && np[1] === "1") nativeBleReady = true;
            }
          } catch (e) {}
        }
        let channel = 0;
        if (bound && !claim) {
          if (this.cloud4gReady) channel = 1;
          else if (this.bleFallbackReady || nativeBleReady) channel = 2;
        }
        const lock = (this.carLock === null || this.carLock === undefined) ? -1 : (this.carLock ? 1 : 0);
        const door = (this.doorOpen === null || this.doorOpen === undefined) ? -1 : (this.doorOpen ? 1 : 0);
        const vRaw = this.carCtrl && this.carCtrl.ac ? this.carCtrl.ac.carVoltage : null;
        let voltageText = "--";
        let voltagePct = 0;
        if (vRaw !== null && vRaw !== undefined && isFinite(Number(vRaw))) {
          const v = Number(vRaw);
          voltageText = (Math.round(v * 10) / 10).toFixed(1) + "V";
          voltagePct = Math.max(0, Math.min(100, Math.round((v - 10) / 4 * 100)));
        }
        updateP408WidgetState(
          this.brandName || "标致 408",
          bound,
          claim,
          channel,
          lock,
          door,
          !!this.carRunning,
          !!this.engineStarting,
          voltageText,
          voltagePct,
          this.displaySignalBars
        );
        let carImagePath = "";
        try {
          carImagePath = uni.getStorageSync("carImagePath") || "";
          if (carImagePath && typeof plus !== "undefined" && plus.io && plus.io.convertLocalFileSystemURL) {
            carImagePath = plus.io.convertLocalFileSystemURL(carImagePath) || carImagePath;
          }
        } catch (e) {}
        updateP408WidgetCarImage(carImagePath);
        if (bound && params) {
          updateP408WidgetMqttConfig(
            String(params.host || ""),
            Number(params.port || 8084) || 8084,
            String(params.dev || ""),
            String(params.appUser || ""),
            String(params.appPass || ""),
            String(params.ownerToken || ""),
            !!params.isShare
          );
        } else {
          // 解绑/被踢后立即清掉原生卡片保存的 MQTT 凭证，避免脱绑手机仍能后台控车
          updateP408WidgetMqttConfig("", 0, "", "", "", "", false);
        }
      } catch (e) {}
      // #endif
    },

    consumeWidgetAction() {
      // #ifdef APP-PLUS
      try {
        if (typeof plus === "undefined" || !plus.android) return;
        const main = plus.android.runtimeMainActivity();
        const intent = main.getIntent();
        if (!intent) return;
        const act = plus.android.invoke(intent, "getStringExtra", "p408_widget_action");
        if (!act) return;
        plus.android.invoke(intent, "removeExtra", "p408_widget_action");
        setTimeout(() => { this.runWidgetAction(String(act)); }, 350);
      } catch (e) {
        console.warn("[WIDGET] consume action failed", e);
      }
      // #endif
    },

    runWidgetAction(act) {
      if (act === "open") {
        this.requestSyncThrottled();
        return;
      }
      if (["lock", "unlock", "trunk", "engine_start", "engine_stop"].indexOf(act) < 0) return;
      const isEngine = act === "engine_start" || act === "engine_stop";
      const go = () => {
        const key = isEngine ? "engine" : act;
        if (this.isBtnCooling(key) || this[key + "InFlight"]) return;
        if (!isEngine && this.doorActionInProgress) return;
        if (act === "lock") this.doLock();
        else if (act === "unlock") this.doUnlock();
        else if (act === "trunk") this.doTrunk();
        else if (act === "engine_start") this.doEngine(true, true);
        else if (act === "engine_stop") this.doEngine(false, true);
      };
      if (this.cloudConnected || this.bleFallbackReady) {
        setTimeout(go, 150);
        return;
      }
      if (this.pageVisible && !this.cloudConnecting && !this.cloudAsleep) {
        // 桌面卡片拉起 APP 时立即主动重连，不能只等 waitCloudConnected 空等
        this.startCloud();
      }
      this.waitCloudConnected(2500).then((ok) => {
        if (ok) setTimeout(go, 150);
        else if (this.bleFallbackReady) setTimeout(go, 150);
        else uni.showToast({ title: "云端未连接，指令未发送", icon: "none" });
      });
    },

    sendOwnerClaim() {
      const params = this.getCloudParams();
      if (!params || !this.cloudConnected) return Promise.resolve(false);
      return publishCmd(params, { owner_claim: true }, true).then((ok) => {
        console.log("[MQTT] owner claim", ok);
        return ok;
      });
    },

    maybeSendShareRevoke() {
      const params = this.getCloudParams();
      if (!params || params.isShare || !params.shareRevokePending) return Promise.resolve(false);
      if (this.claimPending || !this.cloudConnected || !this.connected4g || !this.pageVisible) return Promise.resolve(false);
      clearTimeout(this.shareRevokeTimer);
      this.shareRevokeTimer = null;
      return publishCmdAck(params, { owner_claim: true, role: "share", owner: genOwnerToken() }, 5000).then((r) => {
        if (r && r.ok && r.code === 200) {
          this.markShareRevoked();
          return true;
        }
        if (r && r.offline) return false;
        const p2 = this.getCloudParams();
        if (this.pageVisible && p2 && !p2.isShare && p2.shareRevokePending) {
          this.shareRevokeTimer = setTimeout(() => this.maybeSendShareRevoke(), 3000);
        }
        return false;
      });
    },
    markShareRevoked() {
      const cd = uni.getStorageSync("currentDev") || {};
      if (cd.dev && cd.shareRevokePending) {
        cd.shareRevokePending = false;
        uni.setStorageSync("currentDev", cd);
        const devices = uni.getStorageSync("devices") || [];
        if (Array.isArray(devices)) {
          const i = devices.findIndex(x => x && x.host === cd.host && x.dev === cd.dev);
          if (i >= 0) {
            devices[i] = { ...devices[i], shareRevokePending: false };
            uni.setStorageSync("devices", devices);
          }
        }
      }
    },

    markOwnerClaimed() {
      this.claimPending = false;
      clearTimeout(this.claimRetryTimer);
      this.claimRetryTimer = null;
      const cd = uni.getStorageSync("currentDev") || {};
      if (cd.dev && cd.claimPending) {
        cd.claimPending = false;
        uni.setStorageSync("currentDev", cd);
        const devices = uni.getStorageSync("devices") || [];
        if (Array.isArray(devices)) {
          const i = devices.findIndex(x => x && x.host === cd.host && x.dev === cd.dev);
          if (i >= 0) {
            devices[i] = { ...devices[i], claimPending: false };
            uni.setStorageSync("devices", devices);
          }
        }
      }
      this.maybeSendShareRevoke();
    },

    handleKicked() {
      const d = uni.getStorageSync("currentDev") || {};
      const isShare = !!d.isShare;
      clearTimeout(this.claimRetryTimer);
      this.claimRetryTimer = null;
      clearTimeout(this.shareRevokeTimer);
      this.shareRevokeTimer = null;
      this.claimPending = false;
      this.stopCloud();
      this.stopReconnect();
      this.stopHeartbeat();
      this.stopRssiMonitor();
      // #ifdef APP-PLUS
      try { stopP408BgPassive(true); } catch (e) {}
      try { stopP408KeepAlive(); } catch (e) {}
      // #endif
      this.bgNativeOwned = false;
      this.bleConnected = false;
      this.blePaired = false;
      this.bleServiceId = "";
      this.bleWriteCharId = "";
      clearBindingStorage();
      this.bound = false;
      this.connected4g = false;
      this.cloudAsleep = false;
      this.carRunning = false;
      this.carRpm = null;
      this.syncWidgetState(true);
      setTimeout(() => {
        uni.showModal({
          title: isShare ? "共享绑定已失效" : "已在其他手机绑定",
          content: isShare
            ? "该车辆的共享权限已被关闭或已由其他手机重新绑定，本机已自动解除共享绑定。如需继续使用，请重新扫码绑定。"
            : "该车辆已在另一台手机上绑定，本机已自动解除绑定。如需继续使用，请重新扫码绑定。",
          showCancel: false,
          confirmText: "去绑定",
          success: () => { this.goBindPage(); }
        });
      }, 60);
    },
    goBindPage() {
      uni.navigateTo({ url: "/pages/device-bind/device-bind" });
    },

    scheduleIdleTimer() {
      // 4G MQTT 保持常在线，不再因前台空闲自动断开；只有解绑/被踢/应用退出才断开
      clearTimeout(this.idleTimer);
      this.idleTimer = null;
    },
    onUserActivity() {
      if (!this.pageVisible) return;
      if (this.cloudAsleep) {
        this.cloudAsleep = false;
        this.startCloud();
      }
      this.scheduleIdleTimer();
    },
    wakeCloud() {
      this.onUserActivity();
    },
    enterCloudSleep() {
      // 已取消空闲断云端：保持 4G 通道在线
      this.idleTimer = null;
      this.cloudAsleep = false;
    },
    waitCloudConnected(ms) {
      return new Promise((resolve) => {
        const t0 = Date.now();
        const tick = () => {
          if (this.cloudConnected) return resolve(true);
          if (!this.pageVisible || Date.now() - t0 >= ms) return resolve(false);
          setTimeout(tick, 100);
        };
        tick();
      });
    },

    waitOnlineKnown(ms) {
      return new Promise((resolve) => {
        const t0 = Date.now();
        const tick = () => {
          if (this.onlineKnown || !this.cloudConnected || Date.now() - t0 >= ms) return resolve();
          setTimeout(tick, 80);
        };
        tick();
      });
    },

    requestSync() {
      const params = this.getCloudParams();
      if (!params || !this.cloudConnected) return Promise.resolve(false);
      return publishCmd(params, { sync: true }, true);
    },
    requestSyncThrottled() {
      if (!this.cloudConnected) return Promise.resolve(false);
      const now = Date.now();
      if (now - this.lastSyncReqTs < 3000) return Promise.resolve(false);
      this.lastSyncReqTs = now;
      return this.requestSync();
    },

    apiSend(payload, silent) {
      const params = this.getCloudParams();
      if (!params) {
        if (!silent) uni.showToast({ title: "未绑定设备，请先扫码绑定", icon: "none" });
        return Promise.resolve(false);
      }
      if (this.claimPending) {
        if (!silent) uni.showToast({ title: "绑定校验中，请稍候", icon: "none" });
        return Promise.resolve(false);
      }
      this.scheduleIdleTimer();
      const sendNow = (skipOnlineWait) => {
        this.scheduleIdleTimer();
        if (!this.cloudConnected) {
          if (!silent) uni.showToast({ title: "云端未连接，指令未发送", icon: "none" });
          return Promise.resolve(false);
        }
        if (!this.connected4g && !this.onlineKnown && !skipOnlineWait) {
          return this.waitOnlineKnown(500).then(() => sendNow(true));
        }
        if (!this.connected4g && this.onlineKnown) {
          console.warn("[MQTT] 设备离线, 指令已拦截:", payload);
          if (!silent) uni.showToast({ title: "车辆离线，指令未发送", icon: "none" });
          return Promise.resolve(false);
        }
        return publishCmd(params, payload, !!silent).then((ok) => {
          if (!ok && !silent) uni.showToast({ title: "指令发送失败", icon: "none" });
          return ok;
        });
      };
      if (!this.cloudConnected && this.pageVisible) {
        this.cloudAsleep = false;
        // 正在首次连接时不要 stopCloud 重启，否则连续点击会反复清零连接超时；
        // 只有当前没有连接尝试时才立即发起重连。
        if (!this.cloudConnecting) this.startCloud();
        return this.waitCloudConnected(2500).then((ok) => {
          if (!ok) {
            if (!silent) uni.showToast({ title: "云端未连接，指令未发送", icon: "none" });
            return false;
          }
          return sendNow(false);
        });
      }
      return sendNow(false);
    },
    loadSettings() {
      const stopMin = uni.getStorageSync("autoStopMin");
      if (stopMin !== "" && stopMin !== null && stopMin !== undefined && isFinite(Number(stopMin))) {
        this.autoStopMin = Math.max(0, Math.min(60, Math.round(Number(stopMin))));
      } else if (uni.getStorageSync("autoStop15Min") === true) {
        this.autoStopMin = 15;
      }
      const acMin = uni.getStorageSync("autoAcMin");
      if (acMin !== "" && acMin !== null && acMin !== undefined && isFinite(Number(acMin))) {
        this.autoAcMin = Math.max(0, Math.min(60, Math.round(Number(acMin))));
      } else if (uni.getStorageSync("autoAc5Min") === true) {
        this.autoAcMin = 5;
      }

      const ble = uni.getStorageSync("bleCtrlOn");
      if (ble !== "" && ble !== null && ble !== undefined) {
        this.bleCtrlOn = !!ble;
      }
      const cd = uni.getStorageSync("currentDev") || {};
      const peDev = uni.getStorageSync("passiveEntryDev") || "";
      const pe = uni.getStorageSync("passiveEntryOn");
      this.passiveEntryOn = !!pe && (!peDev || peDev === (cd.dev || ""));
      const ur = uni.getStorageSync("passiveUnlockRssi");
      if (ur !== "" && ur !== null && ur !== undefined && isFinite(Number(ur))) {
        this.passiveUnlockRssi = Math.max(-95, Math.min(-35, Math.round(Number(ur))));
      }
      const ar = uni.getStorageSync("passiveAutoRetry");
      if (ar !== "" && ar !== null && ar !== undefined) {
        this.passiveAutoRetry = !!ar;
      }
      this.passiveConnectTrigger = !!uni.getStorageSync("passiveConnectTrigger");
      this.passiveBackgroundOn = !!uni.getStorageSync("passiveBackgroundOn");
    },

    openAutoTimeDlg(kind) {
      if (this.autoTimeInFlight) return;
      const kindNow = kind === "ac" ? "ac" : "stop";
      let min = 1;
      let max = 60;
      if (kindNow === "ac" && this.autoStopMin > 0) {
        max = this.autoStopMin - 1;
      }
      if (kindNow === "stop" && this.autoAcMin > 0) {
        min = this.autoAcMin + 1;
      }
      if (min > max) {
        uni.showToast({
          title: kindNow === "ac"
            ? "自动熄火时间过短，请先调大或关闭熄火"
            : "开空调时间过长，请先调小或关闭开空调",
          icon: "none"
        });
        return;
      }
      const items = [];
      for (let i = min; i <= max; i++) items.push(i);
      this.autoTimeKind = kindNow;
      this.autoTimeItems = items;
      this.autoTimeMin = min;
      const cur = kindNow === "stop" ? this.autoStopMin : this.autoAcMin;
      let pick = cur > 0 ? cur : (kindNow === "stop" ? 15 : 5);
      if (pick < min) pick = min;
      if (pick > max) pick = max;
      this.autoTimePick = pick;
      if (kindNow === "ac" && this.autoStopMin > 0) {
        this.autoTimeHint = "开空调时间需小于熄火时间（" + this.autoStopMin + " 分钟），可选 " + min + "～" + max + " 分钟";
      } else if (kindNow === "stop" && this.autoAcMin > 0) {
        this.autoTimeHint = "熄火时间需大于开空调时间（" + this.autoAcMin + " 分钟），可选 " + min + "～" + max + " 分钟";
      } else {
        this.autoTimeHint = "上下滑动滚轮选择 1～60 分钟";
      }
      this.autoTimeVisible = true;
      this.autoTimeScrollTop = 0;
      this.$nextTick(() => {
        this.autoTimeScrollTop = (pick - min) * uni.upx2px(76);
      });
    },
    closeAutoTimeDlg() {
      if (this.autoTimeInFlight) return;
      this.autoTimeVisible = false;
    },
    onAutoTimeScroll(e) {
      const step = Math.max(1, uni.upx2px(76));
      const top = Math.max(0, Number(e && e.detail && e.detail.scrollTop) || 0);
      const list = this.autoTimeItems;
      const idx = Math.max(0, Math.min(Math.max(0, list.length - 1), Math.round(top / step)));
      this.autoTimePick = list[idx] || this.autoTimeMin;
    },
    saveAutoTime(m) {
      if (this.autoTimeInFlight) return;
      const val = Math.max(0, Math.min(60, Math.round(Number(m) || 0)));
      const isStop = this.autoTimeKind === "stop";
      const stopVal = isStop ? val : this.autoStopMin;
      const acVal = isStop ? this.autoAcMin : val;
      if (stopVal > 0 && acVal > 0 && acVal >= stopVal) {
        uni.showToast({
          title: "开空调时间需小于熄火时间（当前熄火 " + stopVal + " 分钟）",
          icon: "none"
        });
        return;
      }
      const field = isStop ? "autoStopMin" : "autoAcMin";
      const cancelField = isStop ? "autoStopCanceled" : "autoAcCanceled";
      const prev = this[field];
      const prevCanceled = this[cancelField];
      const payload = isStop ? { auto_stop_min: val } : { auto_ac_min: val };
      this.autoTimeInFlight = true;
      this[field] = val;
      this[cancelField] = false;
      uni.setStorageSync(field, val);
      const rollback = () => {
        this.autoTimeInFlight = false;
        this[field] = prev;
        this[cancelField] = prevCanceled;
        uni.setStorageSync(field, prev);
        uni.showToast({ title: "设置未下发，请检查设备在线", icon: "none" });
      };
      this.apiSend(payload).then((ok) => {
        if (!ok) { rollback(); return; }
        this.autoTimeInFlight = false;
        this.autoTimeVisible = false;
      }, rollback);
    },

    applyStateJson(attrs) {
      if (!attrs || typeof attrs !== "object") return;

      const ownParams = this.getCloudParams();
      if (ownParams && ownParams.ownerToken) {
        const fpField = ownParams.isShare ? "own_s" : "own_m";
        if (attrs[fpField] === undefined) {

          if (this.claimPending) this.markOwnerClaimed();
          if (!this.ownerLegacyWarned) {
            this.ownerLegacyWarned = true;
            uni.showToast({ title: "固件版本较旧，建议升级固件", icon: "none", duration: 2500 });
          }
        } else {
          const remoteFp = String(attrs[fpField] || "");
          const myFp = ownerFp(ownParams.ownerToken);
          if (remoteFp === myFp) {
            if (this.claimPending || ownParams.claimPending) this.markOwnerClaimed();
          } else if (this.claimPending) {

            if (this.cloudConnected && !this.claimRetryTimer) {
              this.claimRetryTimer = setTimeout(() => {
                this.claimRetryTimer = null;
                if (this.claimPending && this.cloudConnected) this.sendOwnerClaim();
              }, 1500);
            }
          } else {

            this.handleKicked();
            return;
          }
        }
      }

      // 状态新鲜度判定：
      //   1) 固件 001.000.117 起 status 里带 ts（设备 NTP 时间）→ 直接用报文自身的产生时间，
      //      这样拔卡离线后重连收到的 retained 旧报文会正确显示「x 分钟前更新」；
      //   2) 旧固件没有 ts：在线时按本地接收时间；明确离线时不刷新，
      //      否则每次打开 APP 都会被 retained 报文刷成「刚刚更新」。
      const devTs = Number(attrs.ts) || 0;
      if (devTs > 1600000000 && devTs * 1000 <= Date.now() + 300000) {
        this.stateUpdatedAt = devTs * 1000;
        this.stateAgeNow = Date.now();
      } else if (this.connected4g || !this.onlineKnown) {
        this.touchStateUpdated();
      }
      if (attrs.fw_version !== undefined && attrs.fw_version !== null) {
        const fv = String(attrs.fw_version).trim();
        if (fv) {
          const cd = uni.getStorageSync("currentDev") || {};
          if (fv !== uni.getStorageSync("fwVersion") || (cd.dev || "") !== uni.getStorageSync("fwVersionDev")) {
            uni.setStorageSync("fwVersion", fv);
            uni.setStorageSync("fwVersionDev", cd.dev || "");
          }
        }
      }

      if (attrs.car_running !== undefined) {
        this.carRunning = !!attrs.car_running;

        if (attrs.car_running) {
          this.engineStarting = false;
          this.startFailed = false;
          clearTimeout(this.engineStartingTimer);
          clearTimeout(this.startFailTimer);
          // 运行中不在这里做无感补锁：离开请求统一由固件 lock_after_stop 在熄火后执行
        }
      }

      if (attrs.ac_ready !== undefined) {
        this.acReady = !!attrs.ac_ready;
        if (this.acReady) this.stopHuBoot();
        else if (this.carRunning) this.startHuBoot();
      }

      if (attrs.wind_mode !== undefined) {
        const wm = Number(attrs.wind_mode) || 0;
        if (wm !== this.windMask) this.windMask = wm;
      }

      if (attrs.ac_power !== undefined && attrs.ac_power !== null) {
        this.carCtrl.ac.acPower = this.resolvePending("ac_power", !!attrs.ac_power);

        if (!this.carCtrl.ac.acPower) {
          this.carCtrl.ac.tempStr = "";
          this.tempOpt = null;
          clearTimeout(this.tempOptTimer);
        }
      }

      if (attrs.ac_switch !== undefined) {
        this.carCtrl.ac.acCompressor = this.resolvePending("ac_switch", !!attrs.ac_switch);
      }

      if (attrs.fan_level !== undefined) {
        const lv = Number(attrs.fan_level) || 0;
        this.carCtrl.ac.fanLevel = lv;

        if (this.fanOpt != null && (lv === this.fanOpt || Date.now() - this.fanOptTs > 1200)) {
          this.fanOptClear();
        }
      }

      if (attrs.temp_set_str !== undefined && attrs.temp_set_str !== null) {
        const rep = String(attrs.temp_set_str);
        if (rep === "") {
          this.carCtrl.ac.tempStr = "";
          this.tempTarget = null;
          this.tempOpt = null;
          clearTimeout(this.tempTargetTimer);
          clearTimeout(this.tempOptTimer);
        } else {
          this.carCtrl.ac.tempStr = rep;

          if (this.tempOpt) {
            if (String(this.tempOpt) === rep || Date.now() - this.tempOptTs > 1200) {
              this.tempOpt = null;
              clearTimeout(this.tempOptTimer);
            }
          }

          if (this.tempTarget != null) {
            const tv = this.tempTarget;
            const rv = parseFloat(rep);
            const reached = String(tv) === rep ||
              (typeof tv !== "string" && isFinite(rv) && Math.abs(rv - tv) < 0.01);
            if (reached) {
              this.tempTarget = null;
              clearTimeout(this.tempTargetTimer);
            }
          }
        }
      }

      if (attrs.car_voltage !== undefined && attrs.car_voltage !== null) {
        const cv = Number(attrs.car_voltage);
        this.carCtrl.ac.carVoltage = (isFinite(cv) && cv >= 7) ? cv : null;
      }

      if (attrs.rpm !== undefined && attrs.rpm !== null) {
        const r = Number(attrs.rpm);
        this.carRpm = (isFinite(r) && r >= 0) ? Math.round(r) : null;
      }

      if (attrs.rssi !== undefined && attrs.rssi !== null) {
        const r = Number(attrs.rssi);
        this.signalRssi = (isFinite(r) && r > -200) ? r : null;
      }
      if (attrs.csq !== undefined && attrs.csq !== null) {
        const c = Number(attrs.csq);
        this.signalCsq = (isFinite(c) && c >= 0 && c <= 31) ? c : null;
      }
      if (attrs.signal_bars !== undefined && attrs.signal_bars !== null) {
        const b = Number(attrs.signal_bars);
        this.signalBars = isFinite(b) ? Math.max(0, Math.min(5, Math.round(b))) : 0;
      } else if (this.signalCsq != null) {
        const c = this.signalCsq;
        this.signalBars = c >= 25 ? 5 : c >= 20 ? 4 : c >= 15 ? 3 : c >= 10 ? 2 : c >= 3 ? 1 : 0;
      }

      // 共享用户的“无感入车”是本机独立开关，不跟随车端全局状态，也不得反向改动车主设置
      if (attrs.passive_entry !== undefined && attrs.passive_entry !== null && !(uni.getStorageSync("currentDev") || {}).isShare) {
        const pe = !!attrs.passive_entry;
        const wasPassiveOn = this.passiveEntryOn;
        const cd = uni.getStorageSync("currentDev") || {};
        this.passiveEntryOn = pe;
        uni.setStorageSync("passiveEntryOn", pe);
        if (pe) {
          uni.setStorageSync("passiveEntryDev", cd.dev || "");
          this.ensureBleConnection();
        } else {
          // #ifdef APP-PLUS
          try {
            if (uni.getSystemInfoSync().platform === "android" && (wasPassiveOn || this.bgNativeOwned)) {
              // 无感在其它手机/设置里被关闭时，同步停掉本机原生后台无感服务，避免仍按旧开关触发
              stopP408BgPassive(true);
              stopP408KeepAlive();
            }
          } catch (e) {}
          // #endif
          this.bgNativeOwned = false;
          this.passiveArmed = false;
          this.passiveUnlocked = false;
          this.passiveUnlockPending = false;
          clearTimeout(this.passiveUnlockTimer);
          this.passiveUnlockTimer = null;
          this.passiveUnlockFailed = false;
          this.passiveNearCount = 0;
          this.passiveWeakCount = 0;
          clearTimeout(this.passiveLockTimer);
          this.passiveLockTimer = null;
          this.clearPassiveLeaveRetry();
          this.passivePendingOffLockSent = false;
          this.passivePendingOffLockSending = false;
          this.passivePendingCancelAfterSend = false;
        }
      }

      if (attrs.power_mode !== undefined && attrs.power_mode !== null) {
        const pm = String(attrs.power_mode);
        if (pm === "normal" || pm === "low") {
          const cdPm = uni.getStorageSync("currentDev") || {};
          uni.setStorageSync("powerMode", pm);
          uni.setStorageSync("powerModeDev", cdPm.dev || "");
          uni.$emit("powerModeSync", pm);
        }
      }

      if (attrs.lock_window !== undefined && attrs.lock_window !== null) {
        const lw = !(attrs.lock_window === false || attrs.lock_window === 0 || attrs.lock_window === "0" || attrs.lock_window === "false");
        const cdLw = uni.getStorageSync("currentDev") || {};
        uni.setStorageSync("lockWindow", lw);
        uni.setStorageSync("lockWindowDev", cdLw.dev || "");
        uni.$emit("lockWindowSync", lw);
      }

      if (attrs.car_lock !== undefined && attrs.car_lock !== null) {
        const locked = !!attrs.car_lock;
        const prevLock = this.carLock;
        if (locked && Date.now() < this.unlockStatusIgnoreUntil) {
          // 解锁/启动指令刚发出：短暂忽略解锁前生成的旧 car_lock=true 状态，防止把 passiveUnlocked 清掉后再次触发无感解锁
        } else if (this.passiveUnlockPending && locked) {
          // 无感解锁指令刚发出，状态上报可能还是解锁前的旧值，等指令结果或超时再判定
        } else {
          this.carLock = locked;
          if (!locked) {
            // 只有“已锁 -> 解锁”的状态翻转才代表有人重新解锁车辆，需要取消待熄火锁车；
            // 车辆本来就是解锁状态（例如行驶中离开、待锁等待熄火）时重复上报 car_lock=false 不能取消待锁
            if (prevLock === true && (this.passivePendingOffLockSent || this.passivePendingOffLockSending || this.passiveLeavePending)) {
              this.cancelPassiveOffLock("vehicle_unlocked");
            }
            const wasPending = this.passiveUnlockPending;
            this.passiveUnlockPending = false;
            clearTimeout(this.passiveUnlockTimer);
            this.passiveUnlockTimer = null;
            if (wasPending) {
              this.passiveUnlocked = true;
              this.passiveWasNear = this.passiveIsNearNow();
              this.passiveLastUnlockTs = Date.now();
              this.passiveNearCount = 0;
              this.passiveWeakCount = 0;
              this.carLock = false;
              this.unlockFlashActive = true;
              setTimeout(() => { this.unlockFlashActive = false; }, 2000);
              uni.showToast({ title: "无感入车：已解锁", icon: "none" });
            }
          }
          if (locked) {
            const hadPending = this.passivePendingOffLockSent || this.passivePendingOffLockSending;
            this.passivePendingOffLockSent = false;
            this.passivePendingOffLockSending = false;
            this.passivePendingCancelAfterSend = false;
            this.clearPassiveLeaveRetry();
            this.clearPendingOffLockAck();
            clearTimeout(this.passiveLockTimer);
            this.passiveLockTimer = null;
            // #ifdef APP-PLUS
            try { clearP408BgPendingLock(); } catch (e) {}
            // #endif
            const nearNow = this.passiveIsNearNow();
            if (hadPending) {
              this.passiveUnlocked = false;
              this.passiveWasNear = false;
              this.passiveNearCount = 0;
              this.passiveWeakCount = 0;
              uni.showToast({ title: "已离开且检测到熄火，自动锁车", icon: "none" });
              this.lockFlashActive = true;
              setTimeout(() => { this.lockFlashActive = false; }, 1000);
            } else if (nearNow) {
              // 手动/4G 锁车时人就在附近：抑制本轮无感解锁，避免刚锁上又被无感解开
              this.passiveUnlocked = true;
              this.passiveWasNear = false;
              this.passiveNearCount = 0;
              this.passiveWeakCount = 0;
            } else {
              this.passiveUnlocked = false;
              this.passiveWasNear = false;
              this.passiveNearCount = 0;
              this.passiveWeakCount = 0;
            }
          } else {
            // 车辆已是解锁状态：只按真实且新鲜的近场 RSSI 记录“曾靠近”，防止手机在远处时把他人解锁当成自己靠近后误锁车
            this.passiveUnlocked = true;
            this.passiveWasNear = this.passiveIsNearNow();
          }
        }
      }

      if (attrs.door_open !== undefined && attrs.door_open !== null) {
        this.doorOpen = !!attrs.door_open;
        // 旧固件兼容：只有聚合值、没有分门字段时，不能把聚合值冒充成「左前门」——
        // 否则任意门打开都会显示成「左前门未关」，掩盖真实位置（实车已复现）。
        // 这里保持 doorLf 为空，界面退化为中性的「未关」。
        if (attrs.door_lf === undefined || attrs.door_lf === null) this.doorLf = null;
      }
      if (attrs.door_lf !== undefined && attrs.door_lf !== null) this.doorLf = !!attrs.door_lf;
      if (attrs.door_rf !== undefined && attrs.door_rf !== null) this.doorRf = !!attrs.door_rf;
      if (attrs.door_lr !== undefined && attrs.door_lr !== null) this.doorLr = !!attrs.door_lr;
      if (attrs.door_rr !== undefined && attrs.door_rr !== null) this.doorRr = !!attrs.door_rr;
      if (attrs.trunk_open !== undefined && attrs.trunk_open !== null) this.trunkOpen = !!attrs.trunk_open;

      if (!this.autoTimeInFlight) {
        if (attrs.auto_stop_min !== undefined && attrs.auto_stop_min !== null) {
          const v = Math.max(0, Math.min(60, Math.round(Number(attrs.auto_stop_min) || 0)));
          this.autoStopMin = v;
          uni.setStorageSync("autoStopMin", v);
        } else if (attrs.auto_stop15 !== undefined && attrs.auto_stop15 !== null) {
          const v = attrs.auto_stop15 ? 15 : 0;
          this.autoStopMin = v;
          uni.setStorageSync("autoStopMin", v);
        }
        if (attrs.auto_ac_min !== undefined && attrs.auto_ac_min !== null) {
          const v = Math.max(0, Math.min(60, Math.round(Number(attrs.auto_ac_min) || 0)));
          this.autoAcMin = v;
          uni.setStorageSync("autoAcMin", v);
        } else if (attrs.auto_ac5 !== undefined && attrs.auto_ac5 !== null) {
          const v = attrs.auto_ac5 ? 5 : 0;
          this.autoAcMin = v;
          uni.setStorageSync("autoAcMin", v);
        }
      if (attrs.auto_stop_canceled !== undefined && attrs.auto_stop_canceled !== null) {
          this.autoStopCanceled = !!attrs.auto_stop_canceled;
        }
        if (attrs.auto_ac_canceled !== undefined && attrs.auto_ac_canceled !== null) {
          this.autoAcCanceled = !!attrs.auto_ac_canceled;
        }
      }
      this.syncWidgetState();
    },

    confirmAction(key, title, fn) {
      const cfg = uni.getStorageSync("confirmActions") || {};
      if (!cfg[key]) {
        fn();
        return;
      }
      this.confirmContent = title;
      this.confirmCallback = fn;
      this.confirmVisible = true;
    },
    closeConfirm() {
      this.confirmVisible = false;
      this.confirmCallback = null;
    },
    runConfirm() {
      const fn = this.confirmCallback;
      this.confirmVisible = false;
      this.confirmCallback = null;
      if (fn) fn();
    },
    handleModuleBluetoothSwitch() {
      const title = this.bleCtrlOn ? "关闭蓝牙控车（4G断网兜底）" : "开启蓝牙控车（4G断网兜底）";
      this.confirmAction("ble", title, () => this.doModuleBluetoothSwitch());
    },
    doModuleBluetoothSwitch() {

      this.bleCtrlOn = !this.bleCtrlOn;
      uni.setStorageSync("bleCtrlOn", this.bleCtrlOn);
      if (this.bleCtrlOn) {
        uni.showToast({ title: "蓝牙兜底已开启", icon: "none" });
        this.ensureBleConnection();
      } else if (this.passiveEntryOn) {
        // 无感入车仍需要蓝牙链路做 RSSI，只关闭“蓝牙作为指令兜底”，不断开蓝牙连接
        this.ensureBleConnection();
        uni.showToast({ title: "蓝牙兜底已关闭，4G正常使用", icon: "none" });
      } else {
        this.stopReconnect();
        this.stopHeartbeat();
        this.stopRssiMonitor();
        this.passiveArmed = false;
        this.bleConnected = false;
        this.blePaired = false;
        if (this.bleDeviceId) {
          const did = this.bleDeviceId;
          uni.closeBLEConnection({ deviceId: did, complete: () => {} });
        }
        uni.showToast({ title: "蓝牙兜底已关闭，使用4G控车", icon: "none" });
      }
    },
    needBleLink() {
      // 无感入车需要蓝牙链路做 RSSI；蓝牙控车需要蓝牙链路做 4G 断网兜底，两者互不强制开关
      return this.bleCtrlOn || this.passiveEntryOn;
    },

    ensureBleConnection() {
      if (!this.needBleLink() || this.bgNativeOwned) return;
      ensureBlePermissions().then((ok) => {
        if (ok && !this.bgNativeOwned) this.doEnsureBleConnection();
      });
    },
    doEnsureBleConnection() {
      if (!this.needBleLink() || this.bgNativeOwned) return;
      const savedId = uni.getStorageSync("bleAutoDeviceId");
      uni.getConnectedBluetoothDevices({
        success: (res) => {
          const devs = (res && res.devices) || [];

          const target = savedId ? devs.find(d => d.deviceId === savedId) : null;
          if (target) {

            this.bleConnected = true;
            this.bleDeviceId = target.deviceId;
            this.getBleServices(target.deviceId);
          } else {

            this.bleConnected = false;
            this.blePaired = false;
            this.bleServiceId = "";
            this.bleWriteCharId = "";
            this.autoReconnectBle();
          }
        },
        fail: () => {

          this.bleConnected = false;
          this.bleServiceId = "";
          this.bleWriteCharId = "";
          this.autoReconnectBle();
        }
      });
    },
    handoffToNativeBg() {
      if (this.bgNativeOwned) return;
      let isAndroid = false;
      // #ifdef APP-PLUS
      try { isAndroid = uni.getSystemInfoSync().platform === "android"; } catch (e) {}
      // #endif
      if (!isAndroid) return;
      this.stopReconnect();
      this.stopHeartbeat();
      this.stopRssiMonitor();
      this.passiveArmed = false;
      // 交接给原生前，把未完成/正在排队的离开锁车统一收敛成 pendingOffLock，由原生继续执行；
      // 同时清掉页面 JS 定时器，避免前后台两边同时发指令或抢蓝牙。
      const pendingHandoff = !!(this.passivePendingOffLockSent || this.passivePendingOffLockSending || this.passiveLeavePending || this.passiveLockTimer);
      clearTimeout(this.passiveLockTimer);
      this.passiveLockTimer = null;
      this.clearPassiveLeaveRetry();
      if (pendingHandoff) this.passivePendingOffLockSent = true;
      this.passivePendingOffLockSending = false;
      this.passivePendingCancelAfterSend = false;
      this.bgNativeOwned = true;
      const mac = uni.getStorageSync("bleAutoDeviceId") || this.bleDeviceId || "";
      const token = uni.getStorageSync("bleToken") || "";
      // #ifdef APP-PLUS
      try { appendP408BgLog("handoff mac=" + mac + " token=" + (token ? "1" : "0")); } catch (eLog) {}
      // #endif
      // 先把配置交给原生服务，再断开 uni 蓝牙连接；原生服务延迟 800ms 再连 GATT，避免与页面连接争抢同一设备
      // #ifdef APP-PLUS
      try {
        if (!mac) {
          // 没有 MAC 时原生服务只会静默退避重连（index.uts startBle: mac=="" 直接 return），
          // 后台无感完全不会工作，必须在这里给出可见提示，否则用户只会看到「开关是开的但没用」
          console.warn("[BG] 无已保存的蓝牙 MAC，跳过原生后台交接");
          uni.showToast({ title: "未记录蓝牙设备，后台无感不可用，请到蓝牙页连接一次", icon: "none", duration: 3500 });
        } else {
          const ok = startP408BgPassive(
            mac,
            token,
            getBleKey(),
            this.passiveUnlockRssi,
            !!this.passiveConnectTrigger,
            !!this.passiveAutoRetry,
            // 只在明确已知「已锁」时传 true；未知(null)按未锁处理。
            // 原先传 (carLock !== false) 会在未知态传 true，导致原生侧
            // `if (pendingOffLock && !carLock)` 永不成立 → 熄火后远离不锁车。
            this.carLock === true,
            !!this.carRunning,
            !!this.passiveUnlocked,
            !!this.passiveWasNear,
            !!this.passivePendingOffLockSent,
            // 等 Android 蓝牙栈真正释放前台 GATT 再让原生连，避免 133/两个客户端争抢
            1500,
            (this.getCloudParams() || {}).ownerToken || ""
          );
          console.log("[BG] native passive handoff", ok, mac);
        }
      } catch (e) {
        console.warn("[BG] native passive handoff failed", e);
      }
      // #endif
      const devId = this.bleDeviceId || mac;
      if (devId) {
        try { uni.closeBLEConnection({ deviceId: devId }); } catch (e) {}
      }
      this.bleConnected = false;
      this.blePaired = false;
      this.bleServiceId = "";
      this.bleWriteCharId = "";
    },
    consumeNativeBgState() {
      // #ifdef APP-PLUS
      try {
        const tok = getP408BgToken();
        if (tok) uni.setStorageSync("bleToken", tok);
        // 后台按广播名重新命中过模块时可能已更新 MAC（Air5101S 随机静态地址重启后会变）
        const bgMac = getP408BgMac();
        if (bgMac) {
          uni.setStorageSync("bleAutoDeviceId", bgMac);
          this.bleDeviceId = bgMac;
        }
        const st = getP408BgState();
        if (!st) return;
        const a = st.split(",");
        if (a.length >= 8) {
          this.carLock = a[2] === "1";
          this.passiveUnlocked = a[3] === "1";
          this.passiveWasNear = a[4] === "1";
          this.carRunning = a[7] === "1";
          // 这是原生服务缓存下来的旧状态（可能已经是几分钟/几小时前），
          // 不属于「刚收到车辆数据」，不能刷新状态更新时间，否则拔卡离线也会显示「刚刚更新」。
          const r = parseInt(a[5], 10);
          if (isFinite(r) && r < 0) this.bleRssi = r;
          const pendingOff = a.length >= 9 && a[8] === "1";
          if (pendingOff && !this.carLock && this.passiveEntryOn) {
            // 原生已把待熄火锁车交给固件或正在排队，前台只同步状态，不重复发送
            this.passivePendingOffLockSent = true;
            this.passivePendingOffLockSending = false;
            this.passivePendingCancelAfterSend = false;
            this.clearPassiveLeaveRetry();
          } else {
            this.passivePendingOffLockSent = false;
            this.passivePendingOffLockSending = false;
            this.passivePendingCancelAfterSend = false;
          }
          if (this.carLock === true) {
            this.passivePendingOffLockSent = false;
            this.passiveUnlocked = false;
            this.passiveWasNear = false;
            this.passiveNearCount = 0;
            this.passiveWeakCount = 0;
            clearTimeout(this.passiveLockTimer);
            this.passiveLockTimer = null;
            this.clearPassiveLeaveRetry();
          } else if (pendingOff) {
            this.passiveWasNear = true;
          }
        }
        console.log("[BG] consume native state:", st);
      } catch (e) {}
      // #endif
    },
    sendBleFallbackCommand(bleCmd, opts) {
      return new Promise((resolve) => {
        if (!this.bleFallbackReady) {
          resolve("fail");
          return;
        }
        let done = false;
        let tm = null;
        // 返回 "ok" 写入成功、"fail" 写入失败/未连接、"timeout" 1.5 秒内无写入回调
        const finish = (status) => {
          if (done) return;
          done = true;
          if (tm) clearTimeout(tm);
          resolve(status);
        };
        tm = setTimeout(() => { finish("timeout"); }, 1500);
        const sent = this.sendBleCmd(bleCmd, {
          silent: true,
          onSuccess: () => { finish("ok"); },
          onFail: () => { finish("fail"); }
        });
        if (!sent) finish("fail");
      });
    },

    apiSendWithBleFallback(payload, bleCmd, opts) {
      opts = opts || {};
      // 4G 通道独立维护：前台只要云端未连接就后台重连，不因当前走蓝牙而放弃 4G
      if (this.pageVisible && !this.cloudConnected && !this.cloudConnecting && this.bound && !this.claimPending) {
        this.cloudAsleep = false;
        this.startCloud();
      }
      // 蓝牙已认证可用：本地蓝牙优先，不再等 4G 的 2 秒 PUBACK 超时；蓝牙失败再走 4G
      const canBle = this.bleFallbackReady || (!!opts.bleWithoutCtrl && this.bleConnected && this.blePaired);
      const try4g = (okReason) => {
        return this.apiSend(payload, true).then((ok) => {
          if (ok) {
            if (opts.onChannel) opts.onChannel("4g");
            if (!opts.silent && okReason) uni.showToast({ title: okReason, icon: "none" });
            return true;
          }
          if (!opts.silent) {
            const title = !this.cloudConnected
              ? "4G未连接，指令未发送"
              : (!this.connected4g ? "车辆4G离线，指令未发送" : "指令发送失败");
            uni.showToast({ title, icon: "none" });
          }
          return false;
        });
      };
      if (canBle) {
        return this.sendBleFallbackCommand(bleCmd, { silent: true }).then((st) => {
          if (st === "ok") {
            if (opts.onChannel) opts.onChannel("ble");
            return true;
          }
          console.log("[BLE] 蓝牙优先发送未成功:", st, bleCmd, "改用 4G");
          return try4g(st === "timeout" ? "蓝牙发送超时，已改用4G" : "蓝牙发送失败，已改用4G");
        });
      }
      // 无可用蓝牙：直接走 4G
      return try4g("");
    },

    isBtnCooling(key) {
      return this[key + "CooldownUntil"] > Date.now() || this[key + "Cooldown"] > 0;
    },
    pulseBtn(key) {
      // 点击立即高亮按键背景，确保能看出这次点击已命中
      const prop = key + "HitActive";
      clearTimeout(this.btnHitTimers[key]);
      this[prop] = true;
      this.btnHitTimers[key] = setTimeout(() => { this[prop] = false; }, 900);
    },
    startBtnCooldown(key, ms) {
      const dur = ms || 3000;
      this[key + "CooldownUntil"] = Date.now() + dur;
      this[key + "Cooldown"] = Math.ceil(dur / 1000);
      this.tickBtnCooldowns();
      if (!this.btnCooldownTimer) {
        this.btnCooldownTimer = setInterval(() => this.tickBtnCooldowns(), 200);
      }
    },
    tickBtnCooldowns() {
      let active = false;
      ["lock", "unlock", "engine", "trunk"].forEach((k) => {
        const rem = (this[k + "CooldownUntil"] || 0) - Date.now();
        this[k + "Cooldown"] = rem > 0 ? Math.ceil(rem / 1000) : 0;
        if (rem > 0) active = true;
      });
      if (!active && this.btnCooldownTimer) {
        clearInterval(this.btnCooldownTimer);
        this.btnCooldownTimer = null;
      }
    },

    handleUnlock() {
      if (this.doorGroupBusy) return;
      this.pulseBtn("unlock");
      this.confirmAction("unlock", "解锁", () => this.doUnlock());
    },
    doUnlock() {
      // 解锁动作由固件统一执行：CH4 钥匙供电吸合 2 秒，1 秒后 CH3 解锁吸合 0.8 秒；
      // 通道：蓝牙已认证时优先生效，否则走 4G
      // 锁车/解锁/后备箱三键互锁：任一按键执行中或冷却中，另外两个都不能触发
      if (this.doorActionInProgress) return;
      this.discardPendingOffLock("manual unlock");
      this.pulseBtn("unlock");
      this.startBtnCooldown("unlock");
      const prevPassiveUnlocked = this.passiveUnlocked;
      const prevPassiveWasNear = this.passiveWasNear;
      this.unlockInFlight = true;
      // 手动解锁指令执行期间及完成后 10 秒内抑制无感解锁，避免同一握手重复下发
      this.manualUnlockHoldUntil = Date.now() + 10000;
      // 只短暂忽略解锁前生成的旧锁车状态；不能把后续真实的手动锁车状态也吞掉
      this.unlockStatusIgnoreUntil = Date.now() + 1500;
      this.passiveUnlocked = true;
      if (this.passiveEntryOn && this.passiveIsNearNow()) this.passiveWasNear = true;
      this.passiveNearCount = 0;
      const done = () => { this.unlockInFlight = false; };
      const flash = () => {
        this.unlockFlashActive = true;
        setTimeout(() => { this.unlockFlashActive = false; }, 2000);
      };
      this.apiSendWithBleFallback({ relay3: true }, "unlock", { name: "解锁" }).then((ok) => {
        if (ok) {
          flash();
          // 指令已发出但车端可能因 busy 丢弃（回 ERR:BUSY）：不在这里假定车已解锁，
          // 只记录无感抑制，界面等 STATUS lock=.. / 云端 car_lock 回报再更新。
          this.passiveUnlocked = true;
          if (this.passiveEntryOn && this.passiveIsNearNow()) this.passiveWasNear = true;
          this.passiveNearCount = 0;
          this.syncWidgetState(true);
        } else {
          // 蓝牙和 4G 都没发出去：不能提前把界面改成已解锁，恢复无感状态等待下次触发/重试
          if (this.carLock !== false) {
            this.passiveUnlocked = prevPassiveUnlocked;
            this.passiveWasNear = prevPassiveWasNear;
          }
          this.manualUnlockHoldUntil = 0;
          this.unlockStatusIgnoreUntil = 0;
          this.passiveNearCount = 0;
        }
        done();
      }, () => {
        if (this.carLock !== false) {
          this.passiveUnlocked = prevPassiveUnlocked;
          this.passiveWasNear = prevPassiveWasNear;
        }
        this.manualUnlockHoldUntil = 0;
        this.unlockStatusIgnoreUntil = 0;
        this.passiveNearCount = 0;
        done();
      });
    },
    handleLock() {
      if (this.doorGroupBusy) return;
      this.pulseBtn("lock");
      this.confirmAction("lock", "锁车", () => this.doLock());
    },
    doLock() {
      if (this.doorActionInProgress) return;
      this.discardPendingOffLock("manual lock");
      this.manualUnlockHoldUntil = 0;
      this.pulseBtn("lock");
      this.startBtnCooldown("lock");
      this.lockInFlight = true;
      const done = () => { this.lockInFlight = false; };
      const flash = () => {
        this.lockFlashActive = true;
        setTimeout(() => { this.lockFlashActive = false; }, 1000);
      };
      this.apiSendWithBleFallback({ relay2: true }, "lock", { name: "锁车" }).then((ok) => {
        if (ok) {
          flash();
          // 同样不假定已锁：等 STATUS lock=1 / 云端 car_lock 回报。
          // 人仍在车旁时先抑制本轮无感解锁，避免刚锁上又被无感解开。
          const nearNow = this.passiveLastRssi != null && Number(this.passiveLastRssi) >= this.passiveUnlockRssi;
          this.passiveUnlocked = nearNow;
          this.passiveNearCount = 0;
          this.passiveWeakCount = 0;
          this.syncWidgetState(true);
        }
        done();
      }, done);
    },

    handleTrunk() {
      if (this.doorGroupBusy) return;
      this.pulseBtn("trunk");
      this.confirmAction("trunk", "开启后备箱", () => this.doTrunk());
    },
    doTrunk() {
      if (this.doorActionInProgress) return;
      this.pulseBtn("trunk");
      this.startBtnCooldown("trunk");
      this.trunkInFlight = true;
      const done = () => { this.trunkInFlight = false; };
      const t = setTimeout(done, 6500);
      const finish = () => { clearTimeout(t); done(); };
      this.apiSendWithBleFallback({ trunk_btn: true }, "trunk", { name: "开启后备箱" }).then((ok) => {
        if (ok) {
          this.trunkFlashActive = true;
          setTimeout(() => { this.trunkFlashActive = false; }, 1000);
        }
        finish();
      }, finish);
    },

    handleEngine() {
      if (this.engineInFlight || this.isBtnCooling("engine")) return;
      const start = !this.carRunning;
      this.pulseBtn("engine");
      this.confirmAction("engine", start ? "远程启动车辆" : "远程熄火", () => this.doEngine(start));
    },
    doEngine(start, force) {
      if (this.engineInFlight || this.isBtnCooling("engine")) return;
      if (typeof start !== "boolean") start = !this.carRunning;
      this.engineInFlight = true;
      const release = () => { this.engineInFlight = false; };
      const t = setTimeout(release, 8000);
      const done = () => { clearTimeout(t); release(); this.syncWidgetState(true); };

      if (!force) {
        if (start && (this.carRunning || this.engineStarting)) {
          uni.showToast({ title: "车辆已在启动", icon: "none" }); done(); return;
        }
        if (!start && !this.carRunning && !this.engineStarting) {
          uni.showToast({ title: "车辆已熄火", icon: "none" }); done(); return;
        }
      }
      this.pulseBtn("engine");
      this.startBtnCooldown("engine");
      if (start) this.discardPendingOffLock("manual start");
      const cmd = start ? "start" : "stop";
      const payload = start ? { engine_start_btn: true } : { engine_stop_btn: true };
      const p = this.apiSendWithBleFallback(payload, cmd, { name: start ? "启动" : "熄火" });
      p.then((ok) => {
        if (start && !ok) {
          this.engineStarting = false;
          clearTimeout(this.engineStartingTimer);
          clearTimeout(this.startFailTimer);
          done();
          return;
        }
        if (ok) {
          this.engineFlashActive = true;
          setTimeout(() => { this.engineFlashActive = false; }, 1000);
        }
        done();
      }, () => {
        if (start) {
          this.engineStarting = false;
          clearTimeout(this.engineStartingTimer);
          clearTimeout(this.startFailTimer);
        }
        done();
      });
      if (start) {
        this.engineStarting = true;
        this.startFailed = false;
        this.startHuBoot();
        this.syncWidgetState(true);
        clearTimeout(this.engineStartingTimer);

        this.engineStartingTimer = setTimeout(() => {
          if (this.carRunning) return;
          uni.showToast({ title: "仍在确认启动，请稍候", icon: "none" });
          this.requestSync();
          clearTimeout(this.startFailTimer);
          // 启动确认总超时 30 秒（15 秒先提示仍在确认，再过 15 秒判定失败并释放操作）
          this.startFailTimer = setTimeout(() => {
            if (this.carRunning) return;
            this.engineStarting = false;
            this.startFailed = true;
            this.syncWidgetState(true);
            uni.showToast({ title: "启动失败，请检查车辆后重试", icon: "none" });
            this.requestSync();
          }, 15000);
        }, 15000);

      } else {
        this.stopHuBoot();
      }
    },

    sendAcCmd(payload) {
      if (this.acCmdInFlight) return Promise.resolve(false);
      this.acCmdInFlight = true;
      setTimeout(() => { this.acCmdInFlight = false; }, 800);
      return this.apiSend(payload);
    },

    markAcPending(id, value) {
      this.acPending[id] = { value: value, until: Date.now() + 25000 };
    },
    resolvePending(id, reported) {
      const p = this.acPending[id];
      if (!p) return reported;
      if (p.value === reported || Date.now() >= p.until) {
        delete this.acPending[id];
        return reported;
      }
      return p.value;
    },

    handleAcPower() {

      if (this.acCmdInFlight) return;
      if (!this.carRunning) {
        uni.showToast({ title: "车辆未启动，空调面板不可操作", icon: "none" });
        return;
      }
      const next = !this.carCtrl.ac.acPower;
      const prevTempStr = this.carCtrl.ac.tempStr;
      const prevCompressor = this.carCtrl.ac.acCompressor;
      const prevFanLevel = this.carCtrl.ac.fanLevel;
      const prevTempTarget = this.tempTarget;
      const prevTempOpt = this.tempOpt;
      const prevFanOpt = this.fanOpt;
      const prevPendingSwitch = this.acPending.ac_switch;
      this.carCtrl.ac.acPower = next;
      this.markAcPending("ac_power", next);
      if (!next) {

        this.carCtrl.ac.tempStr = "";
        this.carCtrl.ac.acCompressor = false;
        this.carCtrl.ac.fanLevel = 0;
        this.tempTarget = null;
        this.tempOpt = null;
        clearTimeout(this.tempTargetTimer);
        clearTimeout(this.tempOptTimer);
        this.fanOptClear();
        delete this.acPending.ac_switch;
      }
      this.sendAcCmd({ ac_power: next }).then((ok) => {

        if (ok) return;
        this.carCtrl.ac.acPower = !next;
        // 关闭空调指令失败时，把被临时清掉的温度/压缩机/风量显示完整恢复，避免界面停留在已关闭状态
        if (!next) {
          this.carCtrl.ac.tempStr = prevTempStr;
          this.carCtrl.ac.acCompressor = prevCompressor;
          this.carCtrl.ac.fanLevel = prevFanLevel;
          this.tempTarget = prevTempTarget;
          this.tempOpt = prevTempOpt;
          this.fanOpt = prevFanOpt;
          if (prevTempOpt) {
            clearTimeout(this.tempOptTimer);
            this.tempOptTimer = setTimeout(() => { this.tempOpt = null; }, 2500);
          }
          if (prevFanOpt) {
            clearTimeout(this.fanOptTimer);
            this.fanOptTimer = setTimeout(() => { this.fanOpt = null; }, 2500);
          }
          if (prevPendingSwitch) this.acPending.ac_switch = prevPendingSwitch;
          else delete this.acPending.ac_switch;
        }
        delete this.acPending.ac_power;
      });
    },

    handleAcCompressor() {
      if (this.acCmdInFlight) return;
      if (!this.acCtrlEnabled) return;
      const next = !this.carCtrl.ac.acCompressor;
      this.carCtrl.ac.acCompressor = next;
      this.markAcPending("ac_switch", next);
      this.sendAcCmd({ ac_switch: next }).then((ok) => {

        if (ok) return;
        this.carCtrl.ac.acCompressor = !next;
        delete this.acPending.ac_switch;
      });
    },

    acStepBlocked(cat) {
      const now = Date.now();
      if (cat && now - (this.acCatLast[cat] || 0) < 180) return true;
      return now - this.acStepLast < 80;
    },

    sendAcStep(payload, cat) {
      const now = Date.now();
      if (this.acStepBlocked(cat)) return Promise.resolve(false);
      const params = this.getCloudParams();
      if (!params) {
        uni.showToast({ title: "未绑定设备", icon: "none" });
        return Promise.resolve(false);
      }
      this.acStepLast = now;
      if (cat) this.acCatLast[cat] = now;
      return this.apiSend(payload, false);
    },

    tempMinus() { this.stepTemp(-1); },
    tempPlus() { this.stepTemp(1); },
    stepTemp(d) {
      if (!this.tempCtrlEnabled) return;

      if (this.acStepBlocked("temp")) return;

      const idx = TEMP_STEPS.indexOf(String(this.carCtrl.ac.tempStr));
      if (idx >= 0) {
        const ni = Math.max(0, Math.min(TEMP_STEPS.length - 1, idx + d));
        this.tempOpt = TEMP_STEPS[ni];
        this.tempOptTs = Date.now();
        clearTimeout(this.tempOptTimer);
        this.tempOptTimer = setTimeout(() => { this.tempOpt = null; }, 2500);
      }
      this.sendAcStep(d > 0 ? { temp_up_btn: true } : { temp_down_btn: true }, "temp");
    },

    startHuBoot() {
      this.huBooting = true;
      clearTimeout(this.huBootTimer);
      this.huBootTimer = setTimeout(() => { this.huBooting = false; }, 20000);
    },
    stopHuBoot() {
      this.huBooting = false;
      clearTimeout(this.huBootTimer);
      this.huBootTimer = null;
    },
    fanMinus() {
      if (!this.acCtrlEnabled) return;
      if (this.acStepBlocked("fan")) return;
      this.fanStepEcho(-1);
      this.sendAcStep({ fan_down_btn: true }, "fan").then((ok) => { if (!ok) this.fanOptClear(); });
    },
    fanPlus() {
      if (!this.acCtrlEnabled) return;
      if (this.acStepBlocked("fan")) return;
      this.fanStepEcho(1);
      this.sendAcStep({ fan_up_btn: true }, "fan").then((ok) => { if (!ok) this.fanOptClear(); });
    },

    fanStepEcho(delta) {
      const cur = this.fanOptDisplay;
      let next = null;
      if (cur >= 1 && cur <= 8) next = Math.min(8, Math.max(1, cur + delta));
      else if (cur <= 0) next = 1;
      if (next === null) return;
      this.fanOpt = next;
      this.fanOptTs = Date.now();
      clearTimeout(this.fanOptTimer);
      this.fanOptTimer = setTimeout(() => { this.fanOpt = null; }, 2500);
    },
    fanOptClear() {
      this.fanOpt = null;
      clearTimeout(this.fanOptTimer);
    },
    setWind(dir) {
      const key = WIND_KEY[dir];
      if (!key || !this.acCtrlEnabled) return;
      if (this.acStepBlocked("wind")) return;
      const p = {};
      p[key] = true;

      this.sendAcStep(p, "wind");
    },

    iconSrc(name) {
      const tid = this.themeId || "obsidian";
      // 一坨（violet）主题的车辆控制图标与黄（ember）主题保持一致
      if (tid === "violet" && ["lock", "lock-open", "power", "trunk"].indexOf(name) >= 0) {
        return "/static/svg/ember/" + name + ".svg";
      }
      return "/static/svg/" + tid + "/" + name + ".svg";
    },
    openAcSheet() {
      if (!this.carRunning) return;
      this.acSheetVisible = true;
    },
    closeAcSheet() {
      this.acSheetVisible = false;
    },
    openThemePanel() {
      this.themePanelVisible = true;
    },
    closeThemePanel() {
      this.themePanelVisible = false;
    },
    pickHomeTheme(id) {
      if (!HOME_THEME_IDS.includes(id)) return;
      if (id !== "violet") {
        this.vdEditing = false;
        this.vdGesture = null;
        this.vdDragId = "";
      }
      this.themeId = id;
      this.themeVars = themeStyle(id);
      uni.setStorageSync("appTheme", id);
      applyNavTheme(id);
    },
    pickHomeFont(id) {
      if (!FONT_OPTIONS.some((f) => f.id === id)) return;
      this.appFontId = id;
      uni.setStorageSync("appFont", id);
    },

    loadCtrlLayout() {
      let raw = null;
      try {
        raw = uni.getStorageSync(CTRL_LAYOUT_KEY);
        if (typeof raw === "string" && raw) raw = JSON.parse(raw);
      } catch (e) { raw = null; }
      let order = CTRL_ORDER_DEFAULT.slice();
      let cols = 2;
      let size = "std";
      let iconOnly = false;
      if (raw && typeof raw === "object") {
        if (Array.isArray(raw.order)) {
          const valid = raw.order.filter((k, i, arr) => CTRL_ORDER_DEFAULT.includes(k) && arr.indexOf(k) === i);
          const missing = CTRL_ORDER_DEFAULT.filter((k) => !valid.includes(k));
          order = valid.concat(missing).slice(0, CTRL_ORDER_DEFAULT.length);
        }
        if (raw.cols === 2 || raw.cols === 4) cols = raw.cols;
        if (raw.size === "sm" || raw.size === "std" || raw.size === "lg") size = raw.size;
        iconOnly = !!raw.iconOnly;
      }
      this.ctrlOrder = order;
      this.ctrlCols = cols;
      this.ctrlSize = size;
      this.ctrlIconOnly = iconOnly;
    },
    saveCtrlLayout() {
      try {
        uni.setStorageSync(CTRL_LAYOUT_KEY, {
          order: this.ctrlOrder.slice(),
          cols: this.ctrlCols,
          size: this.ctrlSize,
          iconOnly: this.ctrlIconOnly
        });
      } catch (e) {}
    },
    openCtrlLayout() {
      this.ctrlLayoutVisible = true;
    },
    closeCtrlLayout() {
      this.ctrlLayoutVisible = false;
    },
    setCtrlCols(n) {
      if (n !== 2 && n !== 4) return;
      this.ctrlCols = n;
      this.saveCtrlLayout();
    },
    setCtrlSize(s) {
      if (s !== "sm" && s !== "std" && s !== "lg") return;
      this.ctrlSize = s;
      this.saveCtrlLayout();
    },
    setCtrlIconOnly(v) {
      this.ctrlIconOnly = !!v;
      this.saveCtrlLayout();
    },
    moveCtrlItem(idx, dir) {
      const j = idx + dir;
      if (idx < 0 || idx >= this.ctrlOrder.length || j < 0 || j >= this.ctrlOrder.length) return;
      const arr = this.ctrlOrder.slice();
      const tmp = arr[idx];
      arr[idx] = arr[j];
      arr[j] = tmp;
      this.ctrlOrder = arr;
      this.saveCtrlLayout();
    },
    resetCtrlLayout() {
      this.ctrlOrder = CTRL_ORDER_DEFAULT.slice();
      this.ctrlCols = 2;
      this.ctrlSize = "std";
      this.ctrlIconOnly = false;
      this.saveCtrlLayout();
    },

    loadVdLayout() {
      const next = JSON.parse(JSON.stringify(VD_MODULE_DEFAULT));
      let raw = null;
      try {
        raw = uni.getStorageSync(VD_LAYOUT_KEY);
        if (typeof raw === "string" && raw) raw = JSON.parse(raw);
      } catch (e) { raw = null; }
      if (raw && typeof raw === "object") {
        VD_MODULES.forEach((m) => {
          const src = raw[m.id];
          const def = VD_MODULE_DEFAULT[m.id];
          if (!src || typeof src !== "object") return;
          const w = Math.max(2, Math.min(VD_COLS, Math.round(Number(src.w) || def.w)));
          const minH = VD_MIN_H[m.id] || 2;
          const h = Math.max(minH, Math.min(40, Math.round(Number(src.h) || def.h)));
          const x = Math.max(0, Math.min(VD_COLS - w, Math.round(Number(src.x) || 0)));
          const y = Math.max(0, Math.min(60, Math.round(Number(src.y) || 0)));
          next[m.id] = { x, y, w, h, z: Math.max(1, Math.round(Number(src.z) || def.z)), frame: src.frame !== false, hidden: src.hidden === true };
        });
      }
      this.vdLayout = next;
    },
    saveVdLayout() {
      try {
        const out = {};
        VD_MODULES.forEach((m) => {
          const L = this.vdLayout[m.id] || VD_MODULE_DEFAULT[m.id];
          out[m.id] = { x: L.x, y: L.y, w: L.w, h: L.h, z: L.z || 1, frame: L.frame !== false, hidden: L.hidden === true };
        });
        uni.setStorageSync(VD_LAYOUT_KEY, out);
      } catch (e) {}
    },
    loadVdCtrlLayout() {
      let raw = null;
      try {
        raw = uni.getStorageSync(VD_CTRL_KEY);
        if (typeof raw === "string" && raw) raw = JSON.parse(raw);
      } catch (e) { raw = null; }
      let order = VD_CTRL_DEFAULT.order.slice();
      let cols = VD_CTRL_DEFAULT.cols;
      let size = VD_CTRL_DEFAULT.size;
      let iconOnly = false;
      if (raw && typeof raw === "object") {
        if (Array.isArray(raw.order)) {
          const valid = raw.order.filter((k, i, arr) => CTRL_ORDER_DEFAULT.includes(k) && arr.indexOf(k) === i);
          const missing = CTRL_ORDER_DEFAULT.filter((k) => !valid.includes(k));
          order = valid.concat(missing).slice(0, CTRL_ORDER_DEFAULT.length);
        }
        if (raw.cols === 2 || raw.cols === 4) cols = raw.cols;
        if (raw.size === "sm" || raw.size === "std" || raw.size === "lg") size = raw.size;
        iconOnly = !!raw.iconOnly;
      }
      this.vdCtrl = { order, cols, size, iconOnly };
    },
    saveVdCtrlLayout() {
      try {
        uni.setStorageSync(VD_CTRL_KEY, {
          order: this.vdCtrl.order.slice(),
          cols: this.vdCtrl.cols,
          size: this.vdCtrl.size,
          iconOnly: this.vdCtrl.iconOnly
        });
      } catch (e) {}
    },
    vdSetCtrlIconOnly(v) {
      this.vdCtrl = { ...this.vdCtrl, iconOnly: !!v };
      this.saveVdCtrlLayout();
    },
    vdCtrlItem(key) {
      const it = this.controlItems.find((x) => x.key === key);
      if (it) return it;
      const meta = CTRL_META[key] || { icon: "lock", name: key };
      return { key, cls: "", icon: meta.icon, label: meta.name, inflight: false, cooling: false, hit: false, flash: false, interlock: false };
    },
    vdFootAction(key) {
      if (key === "ble") this.goBlePage();
      else if (key === "settings") this.goSettings();
      else if (key === "stop") this.openAutoTimeDlg("stop");
      else if (key === "ac") this.openAutoTimeDlg("ac");
    },
    vdCloudTap() {
      if (this.bound && this.cloudAsleep) this.wakeCloud();
    },
    vdFrameOf(id) {
      const L = this.vdLayout[id];
      return !L || L.frame !== false;
    },
    vdToggleFrame(id) {
      const L = this.vdLayout[id] || VD_MODULE_DEFAULT[id];
      const cur = L.frame !== false;
      this.vdLayout = { ...this.vdLayout, [id]: { ...L, frame: !cur } };
      this.saveVdLayout();
    },
    vdIsHidden(id) {
      const L = this.vdLayout[id];
      return !!(L && L.hidden === true);
    },
    vdToggleHidden(id) {
      const L = this.vdLayout[id] || VD_MODULE_DEFAULT[id];
      this.vdLayout = { ...this.vdLayout, [id]: { ...L, hidden: !(L.hidden === true) } };
      this.saveVdLayout();
    },
    pickVdBgImage() {
      uni.chooseImage({
        count: 1,
        sizeType: ["compressed"],
        sourceType: ["album", "camera"],
        success: (res) => {
          const p = res && res.tempFilePaths && res.tempFilePaths[0];
          if (!p) return;
          const applyBg = (path) => {
            this.vdBgImage = path;
            try { uni.setStorageSync(APP_BG_KEY, path); } catch (e) {}
          };
          // chooseImage 返回的是临时路径，重启或清缓存后会失效，需落盘为持久文件
          if (typeof uni.saveFile === "function") {
            uni.saveFile({
              tempFilePath: p,
              success: (s) => applyBg((s && s.savedFilePath) || p),
              fail: () => applyBg(p)
            });
          } else {
            applyBg(p);
          }
        }
      });
    },
    clearVdBgImage() {
      const old = this.vdBgImage;
      this.vdBgImage = "";
      try {
        uni.removeStorageSync(APP_BG_KEY);
        uni.removeStorageSync(OLD_VD_BG_KEY);
      } catch (e) {}
      if (old) {
        try {
          if (typeof uni.removeSavedFile === "function" && String(old).indexOf("_doc") >= 0) {
            uni.removeSavedFile({ filePath: old, success() {}, fail() {} });
          }
        } catch (e) {}
      }
    },
    vdModuleStyle(id) {
      const L = this.vdLayout[id] || VD_MODULE_DEFAULT[id];
      return {
        left: ((L.x / VD_COLS) * 100) + "%",
        top: (L.y * VD_ROW_RPX) + "rpx",
        width: ((L.w / VD_COLS) * 100) + "%",
        height: (L.h * VD_ROW_RPX) + "rpx",
        zIndex: L.z || 1
      };
    },
    toggleVdEditing() {
      this.vdEditing = !this.vdEditing;
      if (!this.vdEditing) {
        this.vdGesture = null;
        this.vdDragId = "";
        this.saveVdLayout();
      }
    },
    resetVdLayout() {
      this.vdGesture = null;
      this.vdDragId = "";
      this.vdLayout = JSON.parse(JSON.stringify(VD_MODULE_DEFAULT));
      this.saveVdLayout();
      uni.showToast({ title: "已恢复默认布局", icon: "none" });
    },
    vdTouchPoint(e) {
      const t = (e && (e.touches && e.touches[0])) || (e && (e.changedTouches && e.changedTouches[0]));
      if (!t) return null;
      return { x: t.clientX != null ? t.clientX : t.pageX, y: t.clientY != null ? t.clientY : t.pageY };
    },
    vdGestureStart(e, id, mode) {
      if (!this.vdEditing) return;
      const p = this.vdTouchPoint(e);
      if (!p) return;
      const base = this.vdLayout[id] || VD_MODULE_DEFAULT[id];
      let maxZ = 10;
      VD_MODULES.forEach((m) => {
        const L = this.vdLayout[m.id];
        if (L && (L.z || 0) > maxZ) maxZ = L.z;
      });
      const brought = { ...base, z: maxZ + 1 };
      this.vdLayout = { ...this.vdLayout, [id]: brought };
      let ww = 375;
      try {
        const info = uni.getSystemInfoSync();
        if (info && info.windowWidth) ww = info.windowWidth;
      } catch (err) {}
      this.vdGesture = {
        id, mode, sx: p.x, sy: p.y, k: 750 / ww,
        orig: { x: brought.x, y: brought.y, w: brought.w, h: brought.h, z: brought.z }
      };
      this.vdDragId = id;
    },
    vdGestureMove(e) {
      const g = this.vdGesture;
      if (!g) return;
      const p = this.vdTouchPoint(e);
      if (!p) return;
      const cur = this.vdLayout[g.id];
      if (!cur) return;
      const dxRpx = (p.x - g.sx) * g.k;
      const dyRpx = (p.y - g.sy) * g.k;
      const colW = VD_CANVAS_W_RPX / VD_COLS;
      let nx = g.orig.x;
      let ny = g.orig.y;
      let nw = g.orig.w;
      let nh = g.orig.h;
      if (g.mode === "resize") {
        const minH = VD_MIN_H[g.id] || 2;
        const maxW = VD_COLS - g.orig.x;
        nw = Math.max(2, Math.min(maxW, g.orig.w + Math.round(dxRpx / colW)));
        nh = Math.max(minH, Math.min(40, g.orig.h + Math.round(dyRpx / VD_ROW_RPX)));
      } else {
        nx = g.orig.x + Math.round(dxRpx / colW);
        ny = g.orig.y + Math.round(dyRpx / VD_ROW_RPX);
        nx = Math.max(0, Math.min(VD_COLS - nw, nx));
        ny = Math.max(0, Math.min(60, ny));
      }
      // 保留该胶囊原有的无边框/隐藏设置，避免拖动或缩放时被重置
      const moved = { x: nx, y: ny, w: nw, h: nh, z: cur.z || 1 };
      if (cur.frame === false) moved.frame = false;
      if (cur.hidden === true) moved.hidden = true;
      this.vdLayout = { ...this.vdLayout, [g.id]: moved };
    },
    vdGestureEnd() {
      if (!this.vdGesture) return;
      this.vdGesture = null;
      this.vdDragId = "";
      this.saveVdLayout();
    },

    handleControlItem(key) {
      if (key === "lock") this.handleLock();
      else if (key === "unlock") this.handleUnlock();
      else if (key === "engine") this.handleEngine();
      else if (key === "trunk") this.handleTrunk();
    },

    cycleAuto() {
      this.sendAuto(this.autoLast >= 3 ? 1 : this.autoLast + 1);
    },
    sendAuto(n) {
      if (!this.acCtrlEnabled || !n) return;
      this.autoLast = n;
      this.autoFlash = n;
      setTimeout(() => { this.autoFlash = 0; }, 300);
      const p = {};
      p["auto" + n + "_btn"] = true;
      this.sendAcStep(p, "auto").then((ok) => {
        if (!ok && this.autoLast === n) this.autoLast = 0;
        if (!ok) this.fanOptClear();
      });

      this.fanOpt = 9 + n;
      this.fanOptTs = Date.now();
      clearTimeout(this.fanOptTimer);
      this.fanOptTimer = setTimeout(() => { this.fanOpt = null; }, 2500);
    },

    goBlePage() {
      // 蓝牙管理页需要独占蓝牙扫描/连接；暂停首页无感与原生后台交接，返回首页时在 onShow 重新接管
      this.onBleSubPage = true;
      this.pausedForSettings = true;
      // 蓝牙页连的是同一台设备：先清掉首页持有的 deviceId 并停掉采样，
      // 否则同一条 notify 会被两页各处理一次（ERR:AUTH 时还会各补发一次认证，失败计数翻倍）
      this.bleDeviceId = "";
      this.stopRssiMonitor();
      this.stopHeartbeat();
      uni.navigateTo({ url: "/pages/ble/ble" });
    },

    goSettings() {
      // 设置页的“距离标定”弹窗需要持续读取实时 RSSI
      this.keepBleForSettings = true;
      this.pausedForSettings = true;
      uni.navigateTo({ url: "/pages/settings/settings" });
    },

    startAuthWatch() {
      clearTimeout(this.bleAuthWatchTimer);
      this.bleAuthWatchTimer = setTimeout(() => {
        if (this.bleConnected && !this.blePaired) {
          console.log("[BLE] 认证超时(9s无OK:AUTH), 断开重连");
          this.bleConnected = false;
          uni.closeBLEConnection({ deviceId: this.bleDeviceId });
          this.autoReconnectBle();
        }
      }, 9000);
    },

    autoReconnectBle() {
      // #ifdef APP-PLUS
      if (this.bleConnected || this.bleReconnecting || this.bgNativeOwned) return;
      if (!this.needBleLink()) return;
      const savedId = uni.getStorageSync("bleAutoDeviceId");
      if (!savedId) {
        // 首次没有保存过蓝牙 MAC 时自动扫描车载模块，避免无感入车永远不建立连接
        this.startAutoScanBle();
        return;
      }
      const that = this;
      let retryMs = this.passiveEntryOn ? 1200 : 6000;
      const maxRetryMs = this.passiveEntryOn ? 8000 : 20000;
      const scheduleNext = () => {
        clearTimeout(that.bleReconnectTimer);
        if (that.bleConnected || !that.needBleLink() || that.bgNativeOwned) {
          that.bleReconnectTimer = null;
          return;
        }
        const wait = retryMs;
        retryMs = Math.min(maxRetryMs, Math.round(retryMs * 1.8));
        that.bleReconnectTimer = setTimeout(() => {
          that.bleReconnectTimer = null;
          if (that.bleConnected || that.bleReconnecting || !that.needBleLink() || that.bgNativeOwned) return;
          tryConnect();
        }, wait);
      };
      const tryConnect = () => {
        if (that.bleConnected) { that.stopReconnect(); return; }
        if (that.bleReconnecting) return;
        that.bleReconnecting = true;
        uni.openBluetoothAdapter({
          success: () => {

            uni.createBLEConnection({
              deviceId: savedId,
              success: () => {
                that.bleReconnecting = false;
                that.bleConnected = true;
                that.bleDeviceId = savedId;
                uni.setStorageSync("bleAuto", true);
                uni.setStorageSync("bleAutoDeviceId", savedId);
                that.stopReconnect();
                that.getBleServices(savedId);
              },
              fail: (err) => {

                that.bleReconnecting = false;
                console.log("[BLE] 直接连MAC失败, 退避后重试:", JSON.stringify(err));
                scheduleNext();
              }
            });
          },
          fail: () => {
            that.bleReconnecting = false;
            scheduleNext();
          }
        });
      };
      clearTimeout(this.bleReconnectTimer);
      this.bleReconnectTimer = null;
      tryConnect();
      // #endif
    },
    startAutoScanBle() {
      // #ifdef APP-PLUS
      if (this.bleAutoScanning || this.bleConnected || !this.needBleLink()) return;
      this.bleAutoScanning = true;
      this.bleAutoScanFound = [];
      const that = this;
      const finish = () => {
        that.bleAutoScanning = false;
        try { uni.stopBluetoothDevicesDiscovery(); } catch (e) {}
        if (!that.needBleLink() || that.bleConnected) return;
        const list = that.bleAutoScanFound || [];
        if (list.length) {
          list.sort((a, b) => Number(b.RSSI || b.rssi || -999) - Number(a.RSSI || a.rssi || -999));
          const id = list[0].deviceId;
          if (id) {
            uni.setStorageSync("bleAuto", true);
            uni.setStorageSync("bleAutoDeviceId", id);
            that.autoReconnectBle();
            return;
          }
        }
        setTimeout(() => { if (that.needBleLink() && !that.bleConnected) that.startAutoScanBle(); }, 1200);
      };
      uni.openBluetoothAdapter({
        success: () => {
          if (!this.bleAutoFoundBound) {
            this.bleAutoFoundBound = true;
            uni.onBluetoothDeviceFound((res) => {
              const devs = (res && res.devices) || [];
              devs.forEach((d) => {
                const nm = String((d && (d.name || d.localName)) || "");
                if (!nm || !/air|5101|p408|408|zzz/i.test(nm)) return;
                if (!that.bleAutoScanFound.find((x) => x.deviceId === d.deviceId)) that.bleAutoScanFound.push(d);
              });
            });
          }
          uni.startBluetoothDevicesDiscovery({
            allowDuplicatesKey: true,
            success: () => setTimeout(finish, 2000),
            fail: finish
          });
        },
        fail: () => { this.bleAutoScanning = false; setTimeout(() => { if (this.needBleLink() && !this.bleConnected) this.startAutoScanBle(); }, 1200); }
      });
      // #endif
    },
    stopReconnect() {
      this.bleReconnecting = false;
      this.bleAutoScanning = false;
      clearTimeout(this.bleReconnectTimer);
      this.bleReconnectTimer = null;
      clearTimeout(this.bleReconnectScanTimer);
      this.bleReconnectScanTimer = null;
      try { uni.stopBluetoothDevicesDiscovery(); } catch (e) {}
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

                  // 先注册数据监听，再开启 notify 与认证，避免认证回复早于监听注册而丢失
                  if (!this.bleNotifyBound) {
                    this.bleNotifyBound = true;
                    uni.onBLECharacteristicValueChange((res3) => {
                      // 蓝牙管理页接管期间首页不处理，避免与蓝牙页重复处理同一条数据
                      if (this.onBleSubPage) return;
                      if (res3.deviceId === this.bleDeviceId) {
                        this.handleBleData(res3.value);
                      }
                    });
                  }
                  const beginAuth = () => {
                    // 蓝牙页接管期间由蓝牙页负责认证，首页不得并发认证，
                    // 否则两边交替发 bleKey/token 会互相把对方刚拿到的 token 顶掉
                    if (this.onBleSubPage) return;
                    this.startAuthWatch();
                    this.sendBleAuth();
                  };
                  if (notifyCh) {
                    uni.notifyBLECharacteristicValueChange({
                      deviceId,
                      serviceId: svc.uuid,
                      characteristicId: notifyCh.uuid,
                      state: true,
                      success: beginAuth,
                      fail(err) {
                        console.error("开启notify失败", err);
                        beginAuth();
                      }
                    });
                  } else {
                    beginAuth();
                  }
                }
              },
              fail(err) {
                console.error("获取特征失败", err);
              }
            });
          });

          setTimeout(() => {
            if (!found) {
              uni.showToast({ title: "未找到控制服务", icon: "none" });
            }
          }, 3000);
        },
        fail(err) {
          console.error("获取服务失败", err);
        }
      });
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
          if (token) {
            uni.setStorageSync("bleToken", token);
            // #ifdef APP-PLUS
            try { setP408BgToken(token); } catch (e) {}
            // #endif
          }
          this.bleAuthFailCount = 0;
          this.blePaired = true;
          clearTimeout(this.bleAuthTimer);
          this.onBleAuthed();
        } else if (line === "OK:AUTH") {
          this.bleAuthFailCount = 0;
          this.blePaired = true;
          clearTimeout(this.bleAuthTimer);
          this.onBleAuthed();
        } else if (line === "ERR:AUTH_LOCK") {

          this.blePaired = false;
          clearTimeout(this.bleAuthTimer);
          uni.showToast({ title: "尝试次数过多，请 60 秒后重试", icon: "none" });
        } else if (line === "ERR:AUTH") {

          const hadToken = !!uni.getStorageSync("bleToken");
          // 只有「带着 token 认证却被拒」才说明车端已作废它；
          // 本来就没 token 时删除会把别处刚写入的有效 token 一并清掉
          if (hadToken) {
            uni.removeStorageSync("bleToken");
            // #ifdef APP-PLUS
            try { setP408BgToken(""); } catch (e) {}
            // #endif
          }
          this.blePaired = false;
          this.bleAuthFailCount = (this.bleAuthFailCount || 0) + 1;
          // 固件在连续认证失败后允许用初始密钥重新配对（车端会校验归属指纹）；
          // 这里每轮都重算 auth 行，确保指纹随当前绑定一起带上
          const authLine = this.bleAuthLine();
          if (authLine) {
            this.sendBleCmd(authLine);
            // 车端旧 token 失效时前 3 次失败是重新配对流程的一部分，只在第 3 次提示一次，
            // 避免每次切回前台都弹出“令牌失效/重新配对”吓到用户
            if (this.bleAuthFailCount === 3) {
              uni.showToast({ title: "正在重新配对蓝牙", icon: "none" });
            }
          } else {
            this.stopRssiMonitor();
            uni.showToast({ title: "该车未配置蓝牙密钥，请重新扫码绑定", icon: "none" });
          }
        } else if (line === "ERR:AUTH_NOKEY") {

          this.blePaired = false;
          this.stopRssiMonitor();
          this.stopHeartbeat();
          uni.showToast({ title: "该车未配置蓝牙密钥，请重新扫码绑定", icon: "none" });
        } else if (line === "ERR:NOT_PAIRED") {

          this.blePaired = false;
          this.sendBleAuth();
          uni.showToast({ title: "蓝牙未配对，正在重新配对", icon: "none" });
        } else if (line === "ERR:RUNNING") {

          uni.showToast({ title: "车辆被判为已启动，请先熄火/检查电压", icon: "none" });
          this.engineStarting = false;
          clearTimeout(this.engineStartingTimer);
          clearTimeout(this.startFailTimer);
        } else if (line === "ERR:STARTING") {
          // 启动流程被拒：必须清掉「启动中」，否则界面会一直显示启动中而继电器没有动作
          this.engineStarting = false;
          clearTimeout(this.engineStartingTimer);
          clearTimeout(this.startFailTimer);
          this.syncWidgetState(true);
          uni.showToast({ title: "上次启动仍在确认中，请稍后再试", icon: "none" });
        } else if (line === "ERR:BUSY") {
          uni.showToast({ title: "设备正忙，请稍后再试", icon: "none" });
          this.engineStarting = false;
          clearTimeout(this.engineStartingTimer);
          clearTimeout(this.startFailTimer);
        } else if (line === "OK:UNPAIRED") {
          uni.removeStorageSync("bleToken");
          // #ifdef APP-PLUS
          try { setP408BgToken(""); } catch (e) {}
          // #endif
          this.blePaired = false;
          uni.showToast({ title: "已解除配对" });
        } else if (line.indexOf("STATUS ") === 0) {
          this.applyBleStatusLine(line);
        }
      }
    },
    applyBleStatusLine(line) {
      // 蓝牙前台状态：固件在认证成功、锁车/解开发动机状态变化及无感待锁时回传
      // 4G 不可用时（蓝牙兜底场景）也必须靠它刷新状态，不能只等云端 status
      if (!line || line.indexOf("STATUS ") !== 0) return;
      const lockIdx = line.indexOf("lock=");
      const runIdx = line.indexOf("run=");
      const pendIdx = line.indexOf("pend=");
      const hasLock = lockIdx >= 0;
      const newLock = hasLock ? line.substring(lockIdx + 5, lockIdx + 6) === "1" : this.carLock;
      const newRun = runIdx >= 0 ? line.substring(runIdx + 4, runIdx + 5) === "1" : this.carRunning;
      const pend = pendIdx >= 0 && line.substring(pendIdx + 5, pendIdx + 6) === "1";
      if (pend && (this.passivePendingOffLockSending || this.passivePendingOffLockSent)) {
        this.passivePendingOffLockAcked = true;
        clearTimeout(this.passivePendingAckTimer);
        this.passivePendingAckTimer = null;
        this.passivePendingOffLockSent = true;
        if (!this.passivePendingOffLockSending) this.clearPassiveLeaveRetry();
      }
      let changed = false;
      if (hasLock && newLock !== this.carLock) {
        if (newLock && Date.now() < this.unlockStatusIgnoreUntil) {
          // 解锁指令刚发出，忽略解锁前生成的旧锁车状态
        } else if (newLock && this.passiveUnlockPending) {
          // 无感解锁指令刚发出，等解锁结果或超时，不能被旧值回退
        } else {
          this.carLock = newLock;
          changed = true;
          if (newLock) {
            const hadPending = this.passivePendingOffLockSent || this.passivePendingOffLockSending || this.passiveLeavePending;
            this.passivePendingOffLockSent = false;
            this.passivePendingOffLockSending = false;
            this.passivePendingCancelAfterSend = false;
            this.clearPassiveLeaveRetry();
            this.clearPendingOffLockAck();
            clearTimeout(this.passiveLockTimer);
            this.passiveLockTimer = null;
            // #ifdef APP-PLUS
            try { clearP408BgPendingLock(); } catch (e) {}
            // #endif
            const nearNow = this.passiveIsNearNow();
            if (hadPending) {
              this.passiveUnlocked = false;
              this.passiveWasNear = false;
              this.passiveNearCount = 0;
              this.passiveWeakCount = 0;
              uni.showToast({ title: "已离开且检测到熄火，自动锁车", icon: "none" });
              this.lockFlashActive = true;
              setTimeout(() => { this.lockFlashActive = false; }, 1000);
            } else if (nearNow) {
              this.passiveUnlocked = true;
              this.passiveWasNear = false;
              this.passiveNearCount = 0;
              this.passiveWeakCount = 0;
            } else {
              this.passiveUnlocked = false;
              this.passiveWasNear = false;
              this.passiveNearCount = 0;
              this.passiveWeakCount = 0;
            }
          } else {
            if (this.passivePendingOffLockSent || this.passivePendingOffLockSending || this.passiveLeavePending) {
              this.cancelPassiveOffLock("vehicle_unlocked");
            }
            const wasPending = this.passiveUnlockPending;
            this.passiveUnlockPending = false;
            clearTimeout(this.passiveUnlockTimer);
            this.passiveUnlockTimer = null;
            this.passiveUnlockFailed = false;
            this.passiveUnlocked = true;
            // 远处钥匙/他人解锁时不能记为“已靠近”，否则按 RSSI 离开判断会在几秒后误锁车
            this.passiveWasNear = this.passiveIsNearNow();
            this.passiveNearCount = 0;
            this.passiveWeakCount = 0;
            if (wasPending) {
              this.passiveLastUnlockTs = Date.now();
              this.unlockFlashActive = true;
              setTimeout(() => { this.unlockFlashActive = false; }, 2000);
              uni.showToast({ title: "无感入车：已解锁", icon: "none" });
            }
          }
        }
      }
      if (pendIdx >= 0 && !pend && this.passivePendingOffLockSent && !this.passivePendingOffLockSending && this.passivePendingOffLockAcked) {
        // 固件已清除待锁（其它手机取消/启动/解锁等），同步释放本地状态，避免无感锁车状态卡死
        this.passivePendingOffLockSent = false;
        this.passivePendingCancelAfterSend = false;
        this.passiveLeavePending = false;
        this.passiveUnlocked = true;
        this.passiveWasNear = false;
        this.passiveNearCount = 0;
        this.passiveWeakCount = 0;
        clearTimeout(this.passiveLockTimer);
        this.passiveLockTimer = null;
        this.clearPassiveLeaveRetry();
        this.clearPendingOffLockAck();
        // #ifdef APP-PLUS
        try { clearP408BgPendingLock(); } catch (e) {}
        // #endif
      }
      if (runIdx >= 0 && newRun !== this.carRunning) {
        this.carRunning = newRun;
        changed = true;
        if (newRun) {
          this.engineStarting = false;
          this.startFailed = false;
          clearTimeout(this.engineStartingTimer);
          clearTimeout(this.startFailTimer);
        }
      }
      if (hasLock || runIdx >= 0) this.touchStateUpdated();
      if (changed) this.syncWidgetState(true);
    },

    onBleAuthed() {
      clearTimeout(this.bleAuthWatchTimer);
      if (!this.onBleSubPage && (this.pageVisible || this.passiveEntryOn)) this.startHeartbeat();
      if (!this.onBleSubPage) this.startRssiMonitor();

      if (this.passiveEntryOn) {
        const cd = uni.getStorageSync("currentDev") || {};
        const peDev = uni.getStorageSync("passiveEntryDev") || "";
        if (!peDev || peDev === (cd.dev || "")) {
          // 新的蓝牙会话：RSSI 重新采样；已知车辆未锁或本轮已解锁时不要再次触发解锁
          this.passiveUnlocked = this.carLock === true ? false : (this.passiveUnlocked || this.carLock === false);
          this.passiveWasNear = false;
          this.passiveLastRssi = null;
          this.passiveLastRssiTs = 0;
          this.bleRssiFiltered = null;
          this.passiveArmed = !this.pausedForSettings;
          this.passiveUnlockFailed = false;
          this.passiveNearCount = 0;
          this.passiveWeakCount = 0;
          this.passiveNearConfirm = 0;
          if (this.passiveLockTimer) {
            clearTimeout(this.passiveLockTimer);
            this.passiveLockTimer = null;
          }
          // 勾选“连接就触发”：蓝牙认证完成后立即解锁，不再等待 RSSI 距离判断
          if (this.passiveConnectTrigger && !this.pausedForSettings) {
            this.triggerPassiveUnlock(false);
          }
        }
      }
    },

    // 认证行不带归属指纹：当前固件已撤销指纹强制校验，旧固件也不识别带空格的第三段，
    // 统一发送兼容格式，避免后台/前台重连时报“重新配对蓝牙”。
    bleAuthLine() {
      const token = uni.getStorageSync("bleToken");
      const key = token || getBleKey();
      if (!key) return "";
      return "auth " + key;
    },
    sendBleAuth(retries = 0) {
      // 蓝牙页接管期间不参与认证，避免两个页面并发认证互相顶掉 token
      if (this.onBleSubPage) return;
      if (!this.bleConnected || this.blePaired) return;
      const line = this.bleAuthLine();
      if (!line) {
        // 绑定码缺 bleKey：不再回落到可推算密钥，直接提示重新扫码
        this.stopRssiMonitor();
        this.stopHeartbeat();
        uni.showToast({ title: "该车未配置蓝牙密钥，请重新扫码绑定", icon: "none" });
        return;
      }
      const doSend = () => {
        if (this.bleConnected && !this.blePaired) this.sendBleCmd(line);
      };
      if (retries === 0) {
        setTimeout(doSend, 500);
      } else {
        doSend();
      }
      clearTimeout(this.bleAuthTimer);
      this.bleAuthTimer = setTimeout(() => {
        if (!this.blePaired && this.bleConnected && retries < 5) {
          console.log("BLE auth未确认, 重试", retries + 1);
          this.sendBleAuth(retries + 1);
        }
      }, 1500);
    },

    sendBleCmd(cmd, opts) {
      opts = opts || {};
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
        // 控车指令优先用有响应写：写入成功代表链路层已确认，失败才能可靠触发 4G 兜底；
        // 心跳 ping 只是保活、不解析回执，改用无响应写省一次链路往返。
        // 若特征本身不支持有响应写（PROPERTY_WRITE 缺失），只能退回无响应写，否则写入必然失败。
        writeType: (cmd === "ping" || this.bleWriteNoRespOnly) ? "writeNoResponse" : "write",
        success: () => {
          console.log("BLE cmd sent:", cmd);
          if (opts.onSuccess) opts.onSuccess();
        },
        fail: (err) => {
          if (cmd === "ping") {

            console.warn("BLE ping写失败(连接可能断开):", (err && err.errMsg) || "");
          } else {
            console.error("BLE写失败(无响应写无ACK, 可能误报; 以设备端日志'BLE: xxx'为准)", "dev:", this.bleDeviceId, "svc:", this.bleServiceId, "ch:", this.bleWriteCharId, err);

            if (!opts.silent) uni.showToast({ title: "蓝牙指令发送失败", icon: "none" });
          }
          if (opts.onFail) opts.onFail(err);
        }
      });
      return true;
    },

    getBleRssiValue() {
      return new Promise((resolve) => {
        if (!this.bleConnected || !this.bleDeviceId || typeof uni.getBLEDeviceRSSI !== "function") {
          resolve(null);
          return;
        }
        let done = false;
        const finish = (v) => {
          if (done) return;
          done = true;
          const n = Number(v);
          resolve(isFinite(n) && n < 0 ? Math.round(n) : null);
        };
        setTimeout(() => finish(null), 450);
        try {
          uni.getBLEDeviceRSSI({
            deviceId: this.bleDeviceId,
            success: (res) => {
              const v = res && (res.rssi !== undefined ? res.rssi : res.RSSI);
              finish(v);
            },
            fail: () => finish(null)
          });
        } catch (e) {
          finish(null);
        }
      });
    },
    startRssiMonitor() {
      this.stopRssiMonitor();
      this.rssiFailCount = 0;
      this.rssiPolling = false;
      this.rssiMonitoring = true;
      this.scheduleRssiPoll(100);
    },
    // 读到 RSSI 就用 300ms；已解锁后主要任务是监测离开（4 秒时间窗），降到 1 秒足够；
    // 读不到 RSSI 时降到 2 秒，避免整天空转耗电。
    rssiNextDelay() {
      if (!this.bleConnected || !this.blePaired) return 2000;
      if (this.bleRssiFiltered == null) return 2000;
      if (this.passiveUnlocked) return 1000;
      return 300;
    },
    scheduleRssiPoll(delay) {
      if (!this.rssiMonitoring) return;
      if (this.rssiTimer) {
        clearTimeout(this.rssiTimer);
        this.rssiTimer = null;
      }
      this.rssiTimer = setTimeout(async () => {
        this.rssiTimer = null;
        if (!this.rssiMonitoring) return;
        if (!this.bleConnected || !this.blePaired) return;
        try {
          await this.pollBleRssi();
        } catch (e) {
          console.warn("[RSSI] 采样异常", e);
        }
        if (this.rssiMonitoring && this.bleConnected && this.blePaired) {
          this.scheduleRssiPoll(this.rssiNextDelay());
        }
      }, delay);
    },
    stopRssiMonitor() {
      this.rssiMonitoring = false;
      if (this.rssiTimer) {
        clearTimeout(this.rssiTimer);
        this.rssiTimer = null;
      }
    },
    async pollBleRssi() {
      if (!this.bleConnected || !this.blePaired || this.rssiPolling) return;
      this.rssiPolling = true;
      const raw = await this.getBleRssiValue();
      this.rssiPolling = false;
      if (!this.bleConnected || !this.blePaired) return;
      if (raw == null) {
        this.rssiFailCount++;
        // 300ms 采样下连续 6 次读取失败（约 1.8 秒）即回退无 RSSI 解锁，不再长时间等待
        if (this.rssiFailCount >= 6 && !this.rssiUnsupported) {
          this.rssiUnsupported = true;
          if (this.passiveEntryOn && this.passiveArmed && !this.passiveUnlocked) {
            this.triggerPassiveUnlock(true);
          }
        }
        return;
      }
      this.rssiUnsupported = false;
      this.rssiFailCount = 0;
      this.bleRssi = raw;
      let filtered = this.bleRssiFiltered == null ? raw : Math.round(this.bleRssiFiltered * 0.6 + raw * 0.4);
      // 走近时更快跟随（避免平滑滤波把解锁拖慢）；远离突变仍按原逻辑跟随
      if (this.bleRssiFiltered != null) {
        const diff = raw - this.bleRssiFiltered;
        if (diff >= 4 || Math.abs(diff) >= 8) filtered = raw;
      }
      this.bleRssiFiltered = filtered;
      const rssi = filtered;
      const now = Date.now();
      this.passiveLastRssi = rssi;
      this.passiveLastRssiTs = now;
      uni.setStorageSync("bleLastRssi", rssi);
      uni.setStorageSync("bleLastRssiTs", now);

      if (this.passiveEntryOn && this.passiveArmed) {
        const near = rssi >= this.passiveUnlockRssi;
        const rawNear = raw >= this.passiveUnlockRssi;
        const nearNow = near || rawNear;
        if (nearNow) {
          this.passiveWasNear = true;
          this.passiveNearConfirm++;
          if (this.passiveNearConfirm >= 3 && (this.passivePendingOffLockSent || this.passivePendingOffLockSending || this.passiveLeavePending || this.passiveLockTimer)) {
            // 离开后的待锁需要连续 3 拍回到近场才取消，避免刚走远时单拍 RSSI 波动把待熄火锁车取消掉
            this.cancelPassiveOffLock("near");
            if (this.carLock === false) {
              this.passiveUnlocked = true;
              this.passiveWasNear = true;
              this.passiveUnlockFailed = false;
              this.passiveNearCount = 0;
            }
          }
        } else {
          this.passiveNearConfirm = 0;
        }
        if (!this.passiveUnlocked) {
          if (this.passiveConnectTrigger) {
            // 连接就触发模式下解锁已在蓝牙认证时执行；失败且允许自动重试时，首次达到阈值立即补发
            if (this.passiveUnlockFailed && this.passiveAutoRetry && nearNow) {
              this.passiveNearCount++;
              this.triggerPassiveUnlock(false);
            } else {
              this.passiveNearCount = 0;
            }
          } else if (!nearNow) {
            this.passiveNearCount = 0;
            this.passiveUnlockFailed = false;
          } else if (!this.passiveUnlockFailed || this.passiveAutoRetry) {
            // 激进策略：不再等连续两拍，任一采样达到标定阈值就立即解锁
            this.passiveNearCount++;
            this.triggerPassiveUnlock(false);
          } else {
            this.passiveNearCount = 0;
          }
        }
        if (this.passiveWasNear) {
          const lockRssi = this.passiveUnlockRssi - 8;
          if (rssi <= lockRssi) {
            // 离开确认改为 4 秒时间窗，与采样频率解耦：
            // 采样由 300ms 放宽到 1 秒后，确认离开仍是约 4 秒，不会因采样变慢而拖长锁车时间
            if (!this.passiveWeakSince) this.passiveWeakSince = now;
            if (now - this.passiveWeakSince >= 4000) {
              this.passiveWeakSince = 0;
              if (this.carLock === true) {
                // 车辆已被手动/4G/其他手机锁上：不再重复锁，只清本轮状态，下一次靠近正常解锁
                this.passiveUnlocked = false;
                this.passiveWasNear = false;
                this.passiveNearCount = 0;
                this.passiveWeakCount = 0;
              } else {
                // 离开统一交固件 lock_after_stop：已熄火立即锁，仍在运行则等熄火确认后只锁一次
                this.requestPassiveOffLock();
              }
            }
          } else {
            this.passiveWeakCount = 0;
            this.passiveWeakSince = 0;
          }
        } else {
          this.passiveWeakCount = 0;
          this.passiveWeakSince = 0;
        }
      }
    },
    passiveIsNearNow() {
      const r = Number(this.passiveLastRssi);
      const ts = Number(this.passiveLastRssiTs) || 0;
      return this.passiveLastRssi != null && this.passiveLastRssi !== "" && ts > 0
        && Date.now() - ts <= 5000 && isFinite(r) && r >= this.passiveUnlockRssi;
    },
    clearPendingOffLockAck() {
      clearTimeout(this.passivePendingAckTimer);
      this.passivePendingAckTimer = null;
      this.passivePendingOffLockAcked = false;
    },
    triggerPassiveUnlock(fallbackNoRssi) {
      // 无感解锁与手动解锁共用固件 runUnlock：CH4 钥匙供电吸合 2 秒，1 秒后 CH3 解锁吸合 0.8 秒
      if (!this.passiveEntryOn || !this.passiveArmed || this.passiveUnlocked || this.passiveUnlockPending) return;
      // 手动解锁进行中/刚完成：本轮直接抑制，避免靠近时先点解锁、无感又补发一次
      if (this.unlockInFlight || Date.now() < this.manualUnlockHoldUntil) return;
      if (this.carLock === false) {
        // 有待熄火锁车时，需连续靠近确认后才视为返回并取消待锁，防止离开边缘单拍波动误取消
        if ((this.passivePendingOffLockSent || this.passivePendingOffLockSending || this.passiveLeavePending) && this.passiveNearConfirm < 3) return;
        // 车辆本来就是解锁状态：不再重复下发解锁，但需取消待熄火锁车，记录为已解锁，离开时仍可正常无感锁车
        this.cancelPassiveOffLock("approach");
        this.passiveUnlocked = true;
        this.passiveWasNear = true;
        this.passiveUnlockFailed = false;
        this.passiveNearCount = 0;
        return;
      }
      this.discardPendingOffLock("approach");
      const now = Date.now();
      if (now - this.passiveLastUnlockTs < 8000) return;
      if (this.passiveBusy) return;
      this.passiveUnlockFailed = false;
      this.passiveBusy = true;
      this.passiveUnlockPending = true;
      this.passiveNearCount = 0;
      setTimeout(() => { this.passiveBusy = false; }, 1500);
      const failUnlock = (try4g) => {
        if (!this.passiveUnlockPending) return;
        if (try4g && this.cloudConnected && this.connected4g) {
          // 4G 下发后同样等车辆状态 car_lock=false 回报；不提前把 UI 改成已解锁
          this.apiSend({ relay3: true }, true).then((ok) => {
            if (!ok && this.passiveUnlockPending) failUnlock(false);
          });
          clearTimeout(this.passiveUnlockTimer);
          this.passiveUnlockTimer = setTimeout(() => {
            if (this.passiveUnlockPending) {
              this.passiveUnlockPending = false;
              this.passiveUnlocked = false;
              this.passiveUnlockFailed = true;
              this.passiveNearCount = 0;
              this.passiveLastUnlockTs = this.passiveAutoRetry ? 0 : now;
              uni.showToast({ title: "无感解锁失败，稍后自动重试", icon: "none" });
            }
          }, 6000);
          uni.showToast({ title: "蓝牙发送失败，已改用4G解锁", icon: "none" });
          return;
        }
        clearTimeout(this.passiveUnlockTimer);
        this.passiveUnlockTimer = null;
        this.passiveUnlockPending = false;
        this.passiveUnlocked = false;
        this.passiveUnlockFailed = true;
        this.passiveNearCount = 0;
        this.passiveLastUnlockTs = this.passiveAutoRetry ? 0 : now;
        uni.showToast({
          title: this.passiveAutoRetry ? "无感解锁失败，稍后自动重试" : "无感解锁失败，请手动解锁",
          icon: "none"
        });
      };
      const sent = this.sendBleCmd("unlock", {
        silent: true,
        onSuccess: () => {
          // BLE 写入成功只代表进入队列，5~6 秒内等固件上报 car_lock=false 才算解锁成功
          clearTimeout(this.passiveUnlockTimer);
          this.passiveUnlockTimer = setTimeout(() => {
            if (this.passiveUnlockPending) failUnlock(true);
          }, 6000);
        },
        onFail: () => {
          failUnlock(true);
        }
      });
      if (sent) {
        // 写回调可能还没回来，先启动兜底计时
        clearTimeout(this.passiveUnlockTimer);
        this.passiveUnlockTimer = setTimeout(() => {
          if (this.passiveUnlockPending) failUnlock(true);
        }, 6000);
      } else {
        failUnlock(true);
      }
    },
    clearPassiveLeaveRetry() {
      this.passiveLeavePending = false;
      this.passiveLeaveAt = 0;
      clearTimeout(this.passiveLeaveRetryTimer);
      this.passiveLeaveRetryTimer = null;
    },
    stopPassiveLeaveRetryTimer() {
      clearTimeout(this.passiveLeaveRetryTimer);
      this.passiveLeaveRetryTimer = null;
    },
    cancelPendingOffLockRequest(reason) {
      this.clearPassiveLeaveRetry();
      this.clearPendingOffLockAck();
      if (!this.passivePendingOffLockSent && !this.passivePendingOffLockSending) {
        this.passivePendingCancelAfterSend = false;
        return;
      }
      if (this.passivePendingOffLockSending) this.passivePendingCancelAfterSend = true;
      if (this.passivePendingOffLockSent) {
        this.passivePendingOffLockSent = false;
        this.sendCancelPendingOffLockRequest();
      }
      console.log("[PASSIVE] 取消待熄火锁车:", reason);
    },
    cancelPassiveOffLock(reason) {
      clearTimeout(this.passiveLockTimer);
      this.passiveLockTimer = null;
      this.clearPassiveLeaveRetry();
      this.cancelPendingOffLockRequest(reason);
    },
    discardPendingOffLock(reason) {
      // 即将下发解锁/锁车/启动指令：这些指令到达固件后会自行取消待熄火锁车，
      // 这里只清本地状态和定时器，不再额外抢发 cancel_lock_after_stop，避免蓝牙双写冲突
      clearTimeout(this.passiveLockTimer);
      this.passiveLockTimer = null;
      this.clearPassiveLeaveRetry();
      this.clearPendingOffLockAck();
      if (this.passivePendingOffLockSending) {
        this.passivePendingCancelAfterSend = true;
        this.passivePendingOffLockSent = false;
      } else {
        this.passivePendingOffLockSent = false;
        this.passivePendingCancelAfterSend = false;
      }
      console.log("[PASSIVE] 本地清除待熄火锁车:", reason);
    },
    requestPassiveOffLock() {
      if (!this.passiveEntryOn || this.carLock === true) return;
      if (this.passivePendingOffLockSent || this.passivePendingOffLockSending) return;
      if (!this.passiveLeavePending) {
        this.passiveLeavePending = true;
        this.passiveLeaveAt = Date.now();
      } else if (Date.now() - this.passiveLeaveAt >= 60000) {
        this.clearPassiveLeaveRetry();
        console.warn("[PASSIVE] 待熄火锁车请求 60 秒内未能送达，放弃");
        return;
      } else if (this.passiveLeaveRetryTimer) {
        // 已有 3 秒重试定时器在跑：RSSI 轮询每 300ms 只负责累计离开，不重复触发发送
        return;
      }
      this.sendPendingOffLockRequest();
      this.schedulePassiveLeaveRetry();
    },
    schedulePassiveLeaveRetry() {
      if (this.passiveLeaveRetryTimer) return;
      if (!this.passiveLeavePending) return;
      this.passiveLeaveRetryTimer = setTimeout(() => {
        this.passiveLeaveRetryTimer = null;
        if (!this.passiveLeavePending || !this.passiveEntryOn || this.carLock === true) return;
        if (this.passivePendingOffLockSent) return;
        if (Date.now() - this.passiveLeaveAt >= 60000) {
          this.clearPassiveLeaveRetry();
          return;
        }
        if (this.passivePendingOffLockSending) {
          this.schedulePassiveLeaveRetry();
          return;
        }
        this.sendPendingOffLockRequest();
        this.schedulePassiveLeaveRetry();
      }, 3000);
    },
    sendPendingOffLockRequest() {
      if (!this.passiveEntryOn || this.carLock === true) return;
      if (this.passivePendingOffLockSent || this.passivePendingOffLockSending) return;
      this.passivePendingOffLockSending = true;
      this.passivePendingOffLockAcked = false;
      this.passivePendingCancelAfterSend = false;
      let usedChannel = "";
      this.apiSendWithBleFallback({ lock_after_stop: true }, "lock_after_stop", {
        silent: true,
        bleWithoutCtrl: true,
        onChannel: (ch) => { usedChannel = ch; }
      }).then((ok) => {
        this.passivePendingOffLockSending = false;
        if (this.bgNativeOwned) return;
        if (!ok) {
          this.passivePendingCancelAfterSend = false;
          console.warn("[PASSIVE] 待熄火锁车请求发送失败，稍后重试");
          return;
        }
        if (this.passivePendingCancelAfterSend) {
          this.passivePendingCancelAfterSend = false;
          this.sendCancelPendingOffLockRequest();
          return;
        }
        this.passivePendingOffLockSent = true;
        if (usedChannel === "ble" && !this.passivePendingOffLockAcked) {
          // BLE 路径还等固件 pend=1 确认：保留 LeavePending/离开时间，仅停掉旧的 3 秒轮询定时器
          this.stopPassiveLeaveRetryTimer();
        } else {
          this.clearPassiveLeaveRetry();
        }
        this.passiveUnlocked = false;
        this.passiveWasNear = false;
        this.passiveNearCount = 0;
        this.passiveWeakCount = 0;
        this.passiveNearConfirm = 0;
        clearTimeout(this.passiveLockTimer);
        this.passiveLockTimer = null;
        if (usedChannel === "ble" && !this.passivePendingOffLockAcked) {
          // BLE 无响应写成功只代表进入发送队列；1.8 秒内没收到固件 STATUS pend=1 时用 4G 补发一次
          clearTimeout(this.passivePendingAckTimer);
          this.passivePendingAckTimer = setTimeout(() => {
            this.passivePendingAckTimer = null;
            if (!this.passivePendingOffLockSent || this.passivePendingOffLockAcked || this.carLock === true) return;
            this.apiSend({ lock_after_stop: true }, true).then((ok4) => {
              if (ok4) {
                this.passivePendingOffLockAcked = true;
                this.clearPassiveLeaveRetry();
                return;
              }
              // 4G 也没发出去：释放 sent，保留离开时间，让 3 秒重试定时器继续尝试
              this.passivePendingOffLockSent = false;
              this.passivePendingOffLockAcked = false;
              this.passiveLeavePending = true;
              if (!this.passiveLeaveAt) this.passiveLeaveAt = Date.now();
              this.schedulePassiveLeaveRetry();
            });
          }, 1800);
        }
        uni.showToast({ title: "已记录，熄火后自动锁车", icon: "none" });
        console.log("[PASSIVE] 待熄火锁车请求已发送");
      });
    },
    sendCancelPendingOffLockRequest() {
      this.passivePendingOffLockSent = false;
      this.passivePendingCancelAfterSend = false;
      this.clearPendingOffLockAck();
      this.clearPassiveLeaveRetry();
      this.apiSendWithBleFallback({ lock_after_stop: false }, "cancel_lock_after_stop", {
        silent: true,
        bleWithoutCtrl: true
      }).then((ok) => {
        console.log("[PASSIVE] 取消待熄火锁车请求:", ok);
      });
    },
    startHeartbeat() {
      this.stopHeartbeat();
      this.heartbeatTimer = setInterval(() => {
        this.sendBleCmd("ping");
      }, 5000);
    },
    stopHeartbeat() {
      if (this.heartbeatTimer) {
        clearInterval(this.heartbeatTimer);
        this.heartbeatTimer = null;
      }
    },
    isIosPlatform() {
      // #ifdef APP-PLUS
      try { return uni.getSystemInfoSync().platform === "ios"; } catch (e) {}
      // #endif
      return false;
    },
    startIosSilentAudio() {
      // #ifdef APP-PLUS
      try {
        if (uni.getSystemInfoSync().platform !== "ios") return;
        if (this.iosSilentPlayer != null) return;
        const path = "_www/static/p408_bg_silence.wav";
        const that = this;
        const playOnce = () => {
          try {
            if (that.iosSilentPlayer) {
              try { that.iosSilentPlayer.stop(); } catch (e1) {}
              try { that.iosSilentPlayer.close(); } catch (e2) {}
              that.iosSilentPlayer = null;
            }
            const p = plus.audio.createPlayer(path);
            that.iosSilentPlayer = p;
            p.play(
              () => { console.log("[iOS] bg silent audio playing"); },
              (err) => { console.warn("[iOS] bg silent audio play fail", err); }
            );
          } catch (e) {
            console.warn("[iOS] bg silent audio create fail", e);
          }
        };
        playOnce();
        if (this.iosSilentTimer) clearInterval(this.iosSilentTimer);
        // 55 秒静音文件，提前重播保持后台 AVAudioPlayer 持续运行
        this.iosSilentTimer = setInterval(playOnce, 50000);
        console.log("[iOS] bg silent audio keepalive started");
      } catch (e) {
        console.warn("[iOS] bg silent audio keepalive failed", e);
      }
      // #endif
    },
    stopIosSilentAudio() {
      // #ifdef APP-PLUS
      try {
        if (this.iosSilentTimer) {
          clearInterval(this.iosSilentTimer);
          this.iosSilentTimer = null;
        }
        if (this.iosSilentPlayer) {
          try { this.iosSilentPlayer.stop(); } catch (e1) {}
          try { this.iosSilentPlayer.close(); } catch (e2) {}
          this.iosSilentPlayer = null;
          console.log("[iOS] bg silent audio keepalive stopped");
        }
      } catch (e) {
        this.iosSilentPlayer = null;
        console.warn("[iOS] bg silent audio stop failed", e);
      }
      // #endif
    },
    startIosBackgroundGrace() {
      // #ifdef APP-PLUS
      try {
        if (uni.getSystemInfoSync().platform !== "ios") return;
        // Info.plist 已声明 audio 后台模式：用静音音频避免 iOS 后台挂起后 JS 定时器/RSSI/MQTT 全部停摆
        this.startIosSilentAudio();
        if (this.iosBgTaskId != null) return;
        const UIApplication = plus.ios.importClass("UIApplication");
        const app = UIApplication.sharedApplication();
        const that = this;
        const taskId = app.beginBackgroundTaskWithExpirationHandler(function () {
          console.log("[iOS] background task expiring");
          // 只结束 30 秒系统宽限任务；静音音频保活不能在这里停掉
          that.finishIosBgTask();
        });
        if (taskId === undefined || taskId === null) return;
        this.iosBgTaskId = taskId;
        this.iosBgApp = app;
        console.log("[iOS] background grace started, taskId=", taskId);
      } catch (e) {
        console.warn("[iOS] background grace failed", e);
      }
      // #endif
    },
    finishIosBgTask() {
      // #ifdef APP-PLUS
      try {
        if (this.iosBgTaskId == null) return;
        const app = this.iosBgApp || plus.ios.importClass("UIApplication").sharedApplication();
        app.endBackgroundTask(this.iosBgTaskId);
        this.iosBgTaskId = null;
        this.iosBgApp = null;
        console.log("[iOS] background task finished");
      } catch (e) {
        this.iosBgTaskId = null;
        this.iosBgApp = null;
      }
      // #endif
    },
    endIosBackgroundGrace() {
      // #ifdef APP-PLUS
      try {
        this.stopIosSilentAudio();
        this.finishIosBgTask();
      } catch (e) {
        this.iosBgTaskId = null;
        this.iosBgApp = null;
        console.warn("[iOS] background grace end failed", e);
      }
      // #endif
    },
    setBackgroundWakeLock(on) {
      // #ifdef APP-PLUS
      try {
        // 安卓：前台服务由 onShow/设置页在前台时启动并常驻；onHide 只做兜底，不等到后台才首次启动
        const isAndroid = uni.getSystemInfoSync().platform === "android";
        let serviceStarted = false;
        if (isAndroid) {
          try {
            if (on) {
              // 服务已在运行时不要再从后台调用 startForegroundService（Android 12+ 会抛限制异常），
              // 只需保持现有前台服务继续工作。
              let alreadyRunning = false;
              try { alreadyRunning = isP408KeepAliveRunning(); } catch (e) {}
              serviceStarted = alreadyRunning ? true : startP408KeepAlive();
            } else {
              stopP408BgPassive(true);
              stopP408KeepAlive();
            }
          } catch (e) {
            console.warn("[BG] foreground service call failed", e);
          }
        }
        if (!isAndroid) return;
        if (serviceStarted) {
          // startForegroundService 只代表 intent 投递成功，不代表服务真的跑起来了：
          // UTS 插件没打进自定义基座、Android 12+ 后台限制、ROM 省电策略都会让它静默失败。
          // 1.5 秒后回读真实运行标志，把「开关看着是开的、后台无感完全没用」直接暴露到界面。
          setTimeout(() => {
            let running = false;
            try { running = isP408KeepAliveRunning(); } catch (e) {}
            console.log("[BG] foreground service running =", running);
            if (!running && this.pageVisible) {
              uni.showToast({ title: "后台保活服务未启动，无感入车不可用", icon: "none", duration: 4000 });
            }
          }, 1500);
          // 前台服务内部已持有唤醒锁，释放 JS 备用锁
          if (this.bgWakeLock) {
            try { this.bgWakeLock.release(); } catch (e) {}
            this.bgWakeLock = null;
          }
          console.log("[BG] foreground service started");
          return;
        }
        if (!on && this.bgWakeLock) {
          try { this.bgWakeLock.release(); } catch (e) {}
          this.bgWakeLock = null;
          console.log("[BG] fallback wake lock released");
          return;
        }
        if (on && !this.bgWakeLock) {
          const main = plus.android.runtimeMainActivity();
          const pm = main.getSystemService("power");
          plus.android.importClass(pm);
          const lock = pm.newWakeLock(1, "P408:passive");
          lock.setReferenceCounted(false);
          lock.acquire();
          this.bgWakeLock = lock;
          console.log("[BG] fallback wake lock acquired");
        }
      } catch (e) {
        console.warn("[BG] keepalive failed", e);
      }
      // #endif
    }
  }
};
</script>

<style scoped>
@font-face {
  font-family: "P408XingKai";
  src: url("/static/fonts/MaShanZheng.ttf") format("truetype");
  font-weight: 400;
  font-style: normal;
  font-display: swap;
}
@font-face {
  font-family: "P408CaoShu";
  src: url("/static/fonts/LiuJianMaoCao.ttf") format("truetype");
  font-weight: 400;
  font-style: normal;
  font-display: swap;
}
@font-face {
  font-family: "P408Comic";
  src: url("/static/fonts/ZCOOLKuaiLe.ttf") format("truetype");
  font-weight: 400;
  font-style: normal;
  font-display: swap;
}
@font-face {
  font-family: "P408Hand";
  src: url("/static/fonts/LongCang.ttf") format("truetype");
  font-weight: 400;
  font-style: normal;
  font-display: swap;
}

.app {

  height: 100vh;
  height: 100dvh;
  padding: 12rpx 22rpx 0;

  padding-top: calc(var(--status-bar-height, 0px) + 12rpx);

  padding-bottom: 8rpx;
  padding-bottom: calc(env(safe-area-inset-bottom, 0px) + 8rpx);
  box-sizing: border-box;
  display: flex;
  flex-direction: column;
  background: var(--bg-grad);
  color: var(--text, #e9edf3);
  font-family: var(--font-family, -apple-system, BlinkMacSystemFont, "PingFang SC", "Helvetica Neue", sans-serif);
  overflow: hidden;
}
@media screen and (max-height: 640px) {
  .app {
    height: auto;
    min-height: 100vh;
    overflow-x: hidden;
    overflow-y: auto;
    -webkit-overflow-scrolling: touch;
  }
  .hero {
    flex: none;
    height: 34vh;
    min-height: 200rpx;
  }
  .grid {
    flex: none;
    height: 250rpx;
  }
  .ac-foot-row {
    flex: none;
    height: 390rpx;
  }
}
.app::before {

  content: "";
  position: fixed;
  top: -160rpx;
  right: -160rpx;
  width: 560rpx;
  height: 560rpx;
  border-radius: 50%;
  background: radial-gradient(circle at 40% 40%, rgba(var(--accent2-rgb), 0.28), rgba(var(--accent2-rgb), 0) 70%);
  pointer-events: none;
  z-index: 0;
}
.app::after {
  content: "";
  position: fixed;
  bottom: -200rpx;
  left: -120rpx;
  width: 520rpx;
  height: 520rpx;
  border-radius: 50%;
  background: radial-gradient(circle at 50% 50%, rgba(var(--accent-rgb), 0.18), rgba(var(--accent-rgb), 0) 70%);
  pointer-events: none;
  z-index: 0;
}

.top-title {
  position: relative;
  z-index: 1;
  flex: none;
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 10rpx;
  padding: 0 4rpx;
}
.brand-name {
  font-size: 34rpx;
  font-weight: 600;
  letter-spacing: 0.4rpx;
  color: var(--text, #ffffff);
  text-shadow: var(--sticker-text, none);
}
.palette-btn {
  width: 54rpx;
  height: 54rpx;
  flex-shrink: 0;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: 50%;
  background: var(--glass, rgba(255, 255, 255, 0.06));
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.1));
  backdrop-filter: blur(16rpx);
}
.palette-btn:active { transform: scale(0.94); }
.palette-ico {
  font-size: 28rpx;
  line-height: 1;
}
.status-card {
  position: absolute;
  z-index: 2;
  top: 20rpx;
  left: 16rpx;
  right: 16rpx;
  display: flex;
  flex-direction: column;
  gap: 6rpx;
}
.status-line {
  position: relative;
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 8rpx;
  min-width: 0;
}
.status-center {
  position: absolute;
  left: 50%;
  top: 0;
  transform: translateX(-50%);
  z-index: 1;
  height: 40rpx;
  display: flex;
  align-items: center;
  justify-content: center;
}
.status-line.unbound .hero-status {
  max-width: calc(50% - 53rpx);
}
.cloud-hint {
  align-self: flex-start;
  font-size: 22rpx;
  color: var(--warn);
  background: rgba(var(--warn-rgb), 0.12);
  backdrop-filter: blur(20rpx);
  padding: 6rpx 16rpx;
  border-radius: var(--pill-radius, 24rpx);
}
.cloud-hint.sleep {
  color: var(--text-muted, #7c8594);
  background: var(--glass, rgba(255, 255, 255, 0.06));
}
.cloud-hint.unbound-inline {
  align-self: center;
  flex-shrink: 0;
  font-size: 20rpx;
  line-height: 1.2;
  padding: 4rpx 10rpx;
  white-space: nowrap;
}
.status-dots {
  display: flex;
  align-items: center;
  align-self: flex-start;
  flex-shrink: 0;
  margin-left: auto;
  gap: 6rpx;
}
.sig-bars {
  display: flex;
  align-items: flex-end;
  gap: 3rpx;
  height: 40rpx;
  padding: 7rpx 10rpx;
  box-sizing: border-box;
  border-radius: var(--pill-radius, 999rpx);
  background: var(--chip-bg, rgba(0, 0, 0, 0.36));
  backdrop-filter: blur(20rpx);
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.08));
}
.sig-bar {
  width: 5rpx;
  border-radius: 2rpx 2rpx 0 0;
  background: var(--text-dim, rgba(233, 237, 243, 0.28));
  transition: background 0.2s ease;
}
.sig-bar:nth-child(1) { height: 8rpx; }
.sig-bar:nth-child(2) { height: 12rpx; }
.sig-bar:nth-child(3) { height: 16rpx; }
.sig-bar:nth-child(4) { height: 21rpx; }
.sig-bar:nth-child(5) { height: 26rpx; }
.sig-bar.on {
  background: var(--accent);
  box-shadow: 0 0 6rpx rgba(var(--accent-rgb), 0.55);
}
.sd {
  display: inline-flex;
  align-items: center;
  height: 40rpx;
  box-sizing: border-box;
  font-size: 18rpx;
  color: var(--text-dim, rgba(233, 237, 243, 0.4));
  background: var(--chip-bg, rgba(0, 0, 0, 0.36));
  backdrop-filter: blur(20rpx);
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.08));
  padding: 0 10rpx;
  border-radius: var(--pill-radius, 18rpx);
}
.sd.on {
  color: var(--accent);
  border-color: rgba(var(--accent-rgb), 0.5);
  background: rgba(var(--accent-rgb), 0.12);
  box-shadow: 0 0 12rpx rgba(var(--accent-rgb), 0.35);
}

.hero {
  position: relative;
  z-index: 1;
  width: 100%;

  flex: 4.4 1 0;
  min-height: 0;
  display: flex;
  align-items: center;
  justify-content: center;
  background: var(--hero-grad);
  border-radius: var(--card-radius, 28rpx);
  border: none;
  box-shadow: var(--card-shadow, none);
  overflow: hidden;
  margin-bottom: 16rpx;
}
.hero-car {
  width: 92%;
  height: 88%;

  filter: var(--car-filter, none) var(--car-shadow, drop-shadow(0 30rpx 60rpx rgba(0, 0, 0, 0.5)));
}

.hero-bg {
  position: absolute;
  top: 0;
  left: 0;
  width: 100%;
  height: 100%;
  z-index: 0;
}
.hero-status {
  flex: 0 1 auto;
  min-width: 0;
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 8rpx;
}
.hs-engine {
  display: inline-flex;
  align-items: center;
  gap: 6rpx;
  height: 40rpx;
  box-sizing: border-box;
  padding: 0 10rpx;
  border-radius: var(--pill-radius, 999rpx);
  background: var(--chip-bg, rgba(0, 0, 0, 0.36));
  backdrop-filter: blur(20rpx);
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.08));
  font-size: 20rpx;
  font-weight: 600;
  color: var(--text-muted, rgba(233, 237, 243, 0.6));
  letter-spacing: 0.4rpx;
  white-space: nowrap;
}
.hs-engine.running,
.hs-engine.starting,
.hs-engine.failed {
  color: var(--text, #ffffff);
}
.hs-dot {
  width: 10rpx;
  height: 10rpx;
  border-radius: 50%;
  background: rgba(138, 148, 164, 0.65);
  flex-shrink: 0;
}
.hs-engine .hs-dot {
  background: var(--ok, #34d399);
  box-shadow: 0 0 10rpx rgba(var(--ok-rgb, 52, 211, 153), 0.75);
}
.hs-engine.running .hs-dot {
  background: var(--ok, #34d399);
  box-shadow: 0 0 10rpx rgba(var(--ok-rgb, 52, 211, 153), 0.75);
}
.hs-engine.starting .hs-dot {
  background: var(--amber, #fbbf24);
  box-shadow: 0 0 10rpx rgba(var(--amber-rgb, 251, 191, 36), 0.7);
}
.hs-engine.failed .hs-dot {
  background: var(--warn, #f87171);
  box-shadow: 0 0 10rpx rgba(var(--warn-rgb, 248, 113, 113), 0.7);
}
.hs-pill {
  display: inline-flex;
  align-items: center;
  gap: 6rpx;
  height: 40rpx;
  box-sizing: border-box;
  padding: 0 10rpx;
  border-radius: var(--pill-radius, 999rpx);
  background: var(--chip-bg, rgba(0, 0, 0, 0.36));
  backdrop-filter: blur(20rpx);
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.08));
  font-size: 18rpx;
  font-weight: 600;
  color: var(--text-soft, rgba(233, 237, 243, 0.9));
  letter-spacing: 0.3rpx;
  white-space: nowrap;
}
.hs-lock.locked .hs-dot {
  background: var(--ok, #34d399);
  box-shadow: 0 0 10rpx rgba(var(--ok-rgb, 52, 211, 153), 0.75);
}
.hs-lock.unlocked .hs-dot {
  background: var(--amber, #fbbf24);
  box-shadow: 0 0 10rpx rgba(var(--amber-rgb, 251, 191, 36), 0.7);
}
.hs-lock.unlocked .hs-pill-text {
  color: var(--amber, #fbbf24);
}
.hs-lock.unknown .hs-dot {
  background: rgba(138, 148, 164, 0.65);
}
.hs-lock.unknown .hs-pill-text {
  color: var(--text-muted, rgba(233, 237, 243, 0.6));
}
.hs-update {
  color: var(--text-muted, rgba(233, 237, 243, 0.6));
  font-weight: 500;
}
.hs-sub {
  display: block;
  font-size: 16rpx;
  line-height: 1.35;
  color: var(--text-muted, rgba(233, 237, 243, 0.6));
  padding-left: 2rpx;
}
.hs-sub.warn {
  color: var(--warn, #f87171);
}
.hero-meta {
  position: absolute;
  z-index: 1;
  bottom: 20rpx;
  left: 40rpx;
  right: 40rpx;
  display: flex;
  justify-content: center;
  gap: 12rpx;
}
.hm-cell {
  flex: 0 1 164rpx;
  min-width: 0;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  padding: 12rpx 8rpx;
  background: var(--chip-bg, rgba(0, 0, 0, 0.36));
  backdrop-filter: blur(16rpx);
  border-radius: var(--btn-radius-sm, 16rpx);
  border: 1rpx solid var(--line-weak, rgba(255, 255, 255, 0.06));
}
.hm-val {
  font-size: 24rpx;
  font-weight: 600;
  color: var(--text, #ffffff);
  text-shadow: var(--sticker-text, none);
  line-height: 1.1;
  white-space: nowrap;
}
.hm-val.green { color: var(--ok); }
.hm-val.orange { color: var(--amber); }
.hm-val.dim { color: var(--text-dim, rgba(233, 237, 243, 0.45)); }
.hm-val.door-alert {
  display: block;
  max-width: 100%;
  box-sizing: border-box;
  padding: 0 4rpx;
  font-size: 19rpx;
  line-height: 1.2;
  text-align: center;
  white-space: normal;
  word-break: keep-all;
}
.hm-cell.warn .hm-val { color: var(--warn); }

.ctrl-bar {
  position: relative;
  z-index: 1;
  flex: none;
  display: flex;
  justify-content: flex-end;
  align-items: center;
  height: 32rpx;
  margin-bottom: 6rpx;
}
.ctrl-layout-btn {
  display: flex;
  align-items: center;
  gap: 6rpx;
  height: 32rpx;
  padding: 0 14rpx;
  border-radius: 999rpx;
  background: var(--chip-bg, rgba(0, 0, 0, 0.36));
  border: 1rpx solid var(--line-weak, rgba(255, 255, 255, 0.06));
  box-sizing: border-box;
}
.ctrl-layout-btn:active { opacity: 0.72; transform: scale(0.97); }
.ctrl-layout-ico {
  font-size: 16rpx;
  line-height: 1;
  color: var(--text-muted, rgba(233, 237, 243, 0.6));
}
.ctrl-layout-t {
  font-size: 17rpx;
  line-height: 1;
  color: var(--text-muted, rgba(233, 237, 243, 0.6));
  font-weight: 500;
}
.grid {
  position: relative;
  z-index: 1;
  flex: 1.55 1 0;
  min-height: 0;
  display: grid;
  grid-template-columns: 1fr 1fr;
  grid-template-rows: 1fr 1fr;
  gap: 10rpx;
  margin-bottom: 12rpx;
  --gicon: 46rpx;
  --glabel: 22rpx;
  --ggap: 8rpx;
  --gpad: 6rpx;
}
.grid.ctrl-size-sm {
  --gicon: 36rpx;
  --glabel: 19rpx;
  --ggap: 5rpx;
  --gpad: 4rpx;
}
.grid.ctrl-size-lg {
  --gicon: 60rpx;
  --glabel: 25rpx;
  --ggap: 10rpx;
  --gpad: 10rpx;
}
.grid.ctrl-cols-2.ctrl-size-sm { flex: 1.12 1 0; }
.grid.ctrl-cols-2.ctrl-size-std { flex: 1.55 1 0; }
.grid.ctrl-cols-2.ctrl-size-lg { flex: 1.98 1 0; }
.grid.ctrl-cols-4 {
  grid-template-columns: repeat(4, 1fr);
  grid-template-rows: 1fr;
  height: auto;
}
.grid.ctrl-cols-4.ctrl-size-sm { flex: 0 0 94rpx; }
.grid.ctrl-cols-4.ctrl-size-std { flex: 0 0 116rpx; }
.grid.ctrl-cols-4.ctrl-size-lg { flex: 0 0 142rpx; }
.grid.ctrl-icon-only .gicon {
  width: calc(var(--gicon) + 12rpx);
  height: calc(var(--gicon) + 12rpx);
}
.gcard {
  height: auto;
  min-height: 0;
  padding: var(--gpad, 6rpx);
  border-radius: var(--btn-radius, 20rpx);
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: var(--ggap, 8rpx);
  background: var(--glass-grad, linear-gradient(160deg, rgba(255, 255, 255, 0.06) 0%, rgba(255, 255, 255, 0.02) 100%));
  border: var(--btn-line, 1rpx solid var(--line, rgba(255, 255, 255, 0.08)));
  box-shadow: var(--btn-shadow, var(--card-shadow, none));
  box-sizing: border-box;
  transition: all 0.2s ease;
}
.gcard:active { transform: scale(0.97); }
.gcard.g-lock { background: linear-gradient(160deg, rgba(var(--accent-rgb), 0.18) 0%, rgba(var(--accent-rgb), 0.06) 100%); }
.gcard.g-unlock { background: linear-gradient(160deg, rgba(var(--ok-rgb), 0.16) 0%, rgba(var(--ok-rgb), 0.04) 100%); }
.gcard.g-engine { background: linear-gradient(160deg, rgba(var(--amber-rgb), 0.16) 0%, rgba(var(--amber-rgb), 0.04) 100%); }
.gcard.g-ble { background: linear-gradient(160deg, rgba(var(--accent2-rgb), 0.18) 0%, rgba(var(--accent2-rgb), 0.04) 100%); }
.gcard.g-trunk { background: linear-gradient(160deg, rgba(var(--warn-rgb, 255, 159, 67), 0.18) 0%, rgba(var(--warn-rgb, 255, 159, 67), 0.04) 100%); }

.gcard.inflight {
  pointer-events: none;
}
.gcard.cooling {
  pointer-events: none;
}
.gicon {
  width: var(--gicon, 46rpx);
  height: var(--gicon, 46rpx);
  filter: var(--icon-filter, brightness(0) invert(1));
  opacity: 0.9;
}
.gicon.flash {
  opacity: 1;
  transform: scale(1.15);
  transition: all 0.2s ease;
  filter: var(--icon-filter, brightness(0) invert(1)) drop-shadow(0 0 12rpx var(--icon-glow, rgba(255, 255, 255, 0.6)));
}
.glabel {
  font-size: var(--glabel, 22rpx);
  color: var(--text-soft, rgba(255, 255, 255, 0.92));
  font-weight: 500;
  letter-spacing: 0.4rpx;
  text-shadow: var(--sticker-text, none);
}

.ac-foot-row {
  position: relative;
  z-index: 1;
  display: flex;
  gap: 12rpx;
  margin-bottom: 0;
  flex: 2.7 1 0;
  min-height: 0;
}

.ac-card {
  position: relative;
  z-index: 1;
  flex: 17;
  min-width: 0;
  display: flex;
  flex-direction: column;
  justify-content: space-between;
  background: var(--glass-grad, linear-gradient(160deg, rgba(255, 255, 255, 0.07) 0%, rgba(255, 255, 255, 0.02) 100%));
  border: var(--btn-line, 1rpx solid var(--line, rgba(255, 255, 255, 0.08)));
  border-radius: var(--card-radius, 26rpx);
  box-shadow: var(--btn-shadow, var(--card-shadow, none));
  box-sizing: border-box;
  padding: 16rpx 16rpx 14rpx;
  transition: opacity 0.25s ease, transform 0.12s ease;
}
.ac-card.dimmed {
  opacity: 0.38;
}
.ac-card.on {
  border-color: rgba(var(--ok-rgb), 0.3);
}
.ac-head {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 8rpx;
}
.ac-title-row {
  display: flex;
  align-items: center;
  gap: 10rpx;
}
.ac-snow {
  width: 34rpx;
  height: 34rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: 50%;
  background: var(--glass-weak, rgba(255, 255, 255, 0.06));
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.1));
  transition: all 0.3s ease;
}
.ac-snow.on {
  background: rgba(var(--accent-rgb), 0.18);
  border-color: rgba(var(--accent-rgb), 0.55);
  box-shadow: 0 0 12rpx rgba(var(--accent-rgb), 0.35);
}
.ac-snow-i {
  width: 18rpx;
  height: 18rpx;
  filter: var(--icon-filter, brightness(0) invert(1));
  opacity: 0.6;
  transition: all 0.3s ease;
}
.ac-snow.on .ac-snow-i {
  opacity: 1;
  filter: var(--icon-filter, brightness(0) invert(1)) drop-shadow(0 0 6rpx rgba(var(--accent-rgb), 0.8));
}
.ac-title {
  font-size: 25rpx;
  font-weight: 600;
  color: var(--text, #ffffff);
  letter-spacing: 0.5rpx;
  text-shadow: var(--sticker-text, none);
}

.ac-toggle {
  width: 68rpx;
  height: 68rpx;
  border-radius: 50%;
  display: flex;
  align-items: center;
  justify-content: center;
  position: relative;
  background: var(--glass-strong, rgba(255, 255, 255, 0.10));
  border: 1rpx solid var(--line-strong, rgba(255, 255, 255, 0.16));
  transition: background 0.25s ease, border-color 0.25s ease, box-shadow 0.25s ease, transform 0.12s ease;
}
.ac-toggle:active { transform: scale(0.92); }
.ac-toggle.on {
  background: linear-gradient(145deg, rgba(var(--ok-rgb), 0.95), rgba(var(--ok-rgb), 0.62));
  border-color: rgba(var(--ok-rgb), 0.9);
  box-shadow: 0 0 18rpx rgba(var(--ok-rgb), 0.55), inset 0 0 10rpx rgba(255, 255, 255, 0.22);
}
.ac-toggle.locked {
  opacity: 0.35;
  pointer-events: none;
}

.act-ring {
  width: 30rpx;
  height: 30rpx;
  border-radius: 50%;
  border: 3rpx solid var(--text-dim, rgba(233, 237, 243, 0.45));
  border-top-color: transparent;
  position: relative;
  transition: border-color 0.25s ease;
}
.act-bar {
  position: absolute;
  left: 50%;
  top: -5rpx;
  width: 3rpx;
  height: 16rpx;
  margin-left: -1.5rpx;
  border-radius: 2rpx;
  background: var(--text-dim, rgba(233, 237, 243, 0.45));
  transition: background 0.25s ease;
}
.ac-toggle.on .act-ring { border-color: #fff; border-top-color: transparent; }
.ac-toggle.on .act-bar { background: #fff; }

.ac-head-r {
  display: flex;
  align-items: center;
  gap: 8rpx;
}
.ac-badge {
  font-size: 15rpx;
  padding: 3rpx 8rpx;
  border-radius: var(--pill-radius, 999rpx);
  color: var(--text-muted, rgba(233, 237, 243, 0.55));
  background: var(--glass-weak, rgba(255, 255, 255, 0.05));
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.08));
}
.ac-badge.on {
  color: var(--ok);
  border-color: rgba(var(--ok-rgb), 0.5);
  background: rgba(var(--ok-rgb), 0.14);
}
.ac-badge.boot {
  color: #f0b45a;
  border-color: rgba(240, 180, 90, 0.35);
  background: rgba(240, 180, 90, 0.12);
}

.ac-split {
  flex: 1;
  min-height: 0;
  display: flex;
  gap: 10rpx;
  margin-top: 6rpx;
}
.ac-fb {
  width: 188rpx;
  flex-shrink: 0;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 0;
  padding: 6rpx 8rpx;
  box-sizing: border-box;
  border-radius: 14rpx;
  background: var(--glass-weak, rgba(255, 255, 255, 0.045));
  border: 1rpx solid var(--line-weak, rgba(255, 255, 255, 0.06));
}
.ac-fb-temp {
  flex: 2;
  min-height: 0;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 2rpx;
}

.ac-fb-bot {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: row;
  align-items: center;
  justify-content: center;
  gap: 10rpx;
}
.ac-t-num {
  font-size: 64rpx;
  font-weight: 700;
  line-height: 1;
  letter-spacing: -0.5rpx;
  color: var(--text, #ffffff);
  text-shadow: 0 2rpx 12rpx rgba(var(--accent-rgb), 0.35);
}
.ac-t-unit {
  font-size: 18rpx;
  color: var(--text-muted, rgba(233, 237, 243, 0.6));
}
.ac-fb-lv {
  font-size: 26rpx;
  font-weight: 700;
  line-height: 1;
  color: var(--text-soft, rgba(233, 237, 243, 0.9));
}
.ac-fb-lv.auto { font-size: 18rpx; letter-spacing: 1rpx; color: var(--accent); }

.ac-fb-ac {
  font-size: 15rpx;
  line-height: 1;
  letter-spacing: 1rpx;
  padding: 2rpx 10rpx;
  border-radius: 999rpx;
  color: var(--ok);
  background: rgba(var(--ok-rgb), 0.16);
  border: 1rpx solid rgba(var(--ok-rgb), 0.45);
  opacity: 0;
  transition: opacity 0.2s ease;
}
.ac-fb-ac.on { opacity: 1; }

.ac-ctl {
  flex: 1;
  min-width: 0;
  display: flex;
  flex-direction: column;
  gap: 5rpx;
}
.ac-c-row {
  flex: 1;
  min-height: 0;
  display: flex;
  gap: 6rpx;
}
.ac-c-grp {
  flex: 1;
  min-width: 0;
  display: flex;
  gap: 5rpx;
}
.ac-key {
  flex: 1;
  min-width: 0;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: 12rpx;
  background: var(--glass, rgba(255, 255, 255, 0.06));
  border: var(--btn-line, 1rpx solid var(--line, rgba(255, 255, 255, 0.1)));
  transition: background 0.15s ease, transform 0.1s ease;
}
.ac-key:active { transform: scale(0.94); background: var(--glass-strong, rgba(255, 255, 255, 0.13)); }
.ac-key.disabled { opacity: 0.3; pointer-events: none; }
.ac-key.on {
  background: var(--accent-grad, var(--accent));
  border-color: rgba(var(--accent-rgb), 0.6);
  box-shadow: 0 2rpx 10rpx rgba(var(--accent-rgb), 0.3);
}
.ac-key-s {
  font-size: 40rpx;
  font-weight: 600;
  line-height: 1;
  color: var(--text, #ffffff);
}
.ac-key-t {
  font-size: 22rpx;
  font-weight: 600;
  color: var(--text-soft, rgba(233, 237, 243, 0.9));
}
.ac-key.on .ac-key-s,
.ac-key.on .ac-key-t { color: var(--on-accent, #0b0f14); }

.ac-key.acc {
  background: rgba(var(--accent-rgb), 0.22);
  border-color: rgba(var(--accent-rgb), 0.6);
  box-shadow: 0 0 12rpx rgba(var(--accent-rgb), 0.3);
}
.ac-more {
  display: flex;
  align-items: center;
  justify-content: flex-end;
  gap: 4rpx;
  margin-top: 8rpx;
  padding: 12rpx 4rpx 2rpx;
  border-top: 1rpx solid rgba(255, 255, 255, 0.06);
}
.ac-more:active { opacity: 0.7; }
.ac-more.disabled { opacity: 0.35; pointer-events: none; }
.ac-more-t {
  font-size: 22rpx;
  color: var(--text-muted, rgba(233, 237, 243, 0.6));
}
.ac-more-arrow {
  font-size: 24rpx;
  line-height: 1;
  color: var(--text-dim, rgba(233, 237, 243, 0.45));
}

.ac-dlg-mask {
  position: fixed;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  z-index: 60;
  display: flex;
  align-items: center;
  justify-content: center;
  background: var(--mask, rgba(4, 7, 18, 0.68));
  backdrop-filter: blur(14rpx);
  animation: dlg-fade 0.18s ease-out;
}
@keyframes dlg-fade {
  from { opacity: 0; }
  to { opacity: 1; }
}
.ac-dlg {
  width: 650rpx;
  padding: 26rpx 30rpx 24rpx;
  box-sizing: border-box;
  border-radius: var(--card-radius, 32rpx);
  background: linear-gradient(170deg, var(--card) 0%, var(--bg-solid) 100%);
  border: var(--btn-line, 1rpx solid rgba(255, 255, 255, 0.08));
  box-shadow: 0 30rpx 80rpx rgba(0, 0, 0, 0.45);
  animation: dlg-pop 0.24s cubic-bezier(0.2, 0.9, 0.3, 1.2);
}
.ac-dlg.theme-dlg {
  width: 660rpx;
  max-height: 82vh;
  overflow-y: auto;
  box-sizing: border-box;
  padding: 28rpx 26rpx 26rpx;
  border-radius: 40rpx !important;
  background: linear-gradient(168deg, rgba(34, 43, 60, 0.97) 0%, rgba(14, 18, 27, 0.99) 55%, rgba(8, 11, 18, 1) 100%) !important;
  border: 1rpx solid rgba(255, 255, 255, 0.10) !important;
  box-shadow: 0 32rpx 90rpx rgba(0, 0, 0, 0.62), inset 0 1rpx 0 rgba(255, 255, 255, 0.08) !important;
  color: #ffffff;
}
.ac-dlg.theme-dlg::before { display: none !important; }
.theme-dlg .ad-head { padding-bottom: 4rpx; }
.theme-dlg .ad-badge {
  width: 44rpx;
  height: 44rpx;
  background: rgba(61, 220, 132, 0.15) !important;
  border-color: rgba(61, 220, 132, 0.45) !important;
  box-shadow: none !important;
}
.theme-dlg .ad-ico {
  color: #4be39a !important;
  text-shadow: none !important;
  font-size: 24rpx;
}
.theme-dlg .ad-title {
  color: #ffffff !important;
  font-size: 32rpx;
  letter-spacing: 1rpx;
}
.theme-dlg .ad-close {
  background: rgba(255, 255, 255, 0.08) !important;
  border-color: rgba(255, 255, 255, 0.08) !important;
}
.theme-dlg .ad-close-t {
  color: rgba(255, 255, 255, 0.72) !important;
  font-size: 22rpx;
}
.theme-section {
  margin-top: 22rpx;
}
.theme-sec-title {
  display: block;
  font-size: 20rpx;
  font-weight: 500;
  letter-spacing: 1rpx;
  color: rgba(255, 255, 255, 0.5);
  margin-bottom: 12rpx;
}
.theme-colors {
  display: flex;
  gap: 8rpx;
}
.color-item {
  position: relative;
  flex: 1;
  min-width: 0;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 8rpx;
  padding: 12rpx 4rpx 10rpx;
  border-radius: 22rpx;
  background: rgba(255, 255, 255, 0.045);
  border: 1rpx solid rgba(255, 255, 255, 0.07);
}
.color-item.active {
  border-color: rgba(61, 220, 132, 0.8);
  background: rgba(61, 220, 132, 0.1);
  box-shadow: 0 0 0 1rpx rgba(61, 220, 132, 0.2), 0 8rpx 20rpx rgba(0, 0, 0, 0.25);
}
.color-dot {
  position: relative;
  width: 66rpx;
  height: 66rpx;
  border-radius: 50%;
  border: 2rpx solid rgba(255, 255, 255, 0.16);
  box-sizing: border-box;
  overflow: hidden;
  box-shadow: inset 0 2rpx 6rpx rgba(0, 0, 0, 0.35);
}
.color-accent {
  position: absolute;
  right: 10rpx;
  bottom: 9rpx;
  width: 16rpx;
  height: 16rpx;
  border-radius: 50%;
  border: 2rpx solid rgba(255, 255, 255, 0.35);
  box-sizing: border-box;
}
.color-name {
  font-size: 20rpx;
  color: rgba(255, 255, 255, 0.62);
}
.color-item.active .color-name {
  color: #ffffff;
  font-weight: 600;
}
.color-check {
  position: absolute;
  top: 6rpx;
  right: 6rpx;
  width: 26rpx;
  height: 26rpx;
  border-radius: 50%;
  background: #3ddc84;
  display: flex;
  align-items: center;
  justify-content: center;
  box-shadow: 0 2rpx 8rpx rgba(61, 220, 132, 0.45);
}
.color-check-t {
  font-size: 16rpx;
  font-weight: 700;
  color: #05140b;
  line-height: 1;
}
.font-list {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 10rpx;
}
.font-item {
  position: relative;
  min-width: 0;
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  gap: 4rpx;
  padding: 14rpx 16rpx 12rpx;
  border-radius: 22rpx;
  background: rgba(255, 255, 255, 0.055);
  border: 1rpx solid rgba(255, 255, 255, 0.08);
  box-sizing: border-box;
}
.font-item:last-child:nth-child(odd) { grid-column: span 2; }
.font-item.active {
  border-color: rgba(61, 220, 132, 0.8);
  background: rgba(61, 220, 132, 0.1);
  box-shadow: 0 8rpx 20rpx rgba(0, 0, 0, 0.22);
}
.font-item-name {
  width: auto;
  font-size: 19rpx;
  font-weight: 500;
  color: rgba(255, 255, 255, 0.5);
  line-height: 1.1;
}
.font-item.active .font-item-name { color: #4be39a; }
.font-item-demo {
  flex: none;
  width: 100%;
  font-size: 26rpx;
  font-weight: 500;
  color: #ffffff;
  line-height: 1.25;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}
.font-item-check {
  position: absolute;
  top: 10rpx;
  right: 10rpx;
  width: 28rpx;
  height: 28rpx;
  border-radius: 50%;
  background: #3ddc84;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 16rpx;
  font-weight: 700;
  color: #05140b;
  box-shadow: 0 2rpx 8rpx rgba(61, 220, 132, 0.4);
}
.theme-done {
  margin-top: 24rpx;
  height: 76rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: 999rpx;
  background: linear-gradient(135deg, #5ee6a4 0%, #2bcf82 100%);
  box-shadow: 0 10rpx 26rpx rgba(46, 204, 128, 0.35);
}
.theme-done:active { transform: scale(0.985); opacity: 0.92; }
.theme-done-t {
  font-size: 27rpx;
  font-weight: 700;
  letter-spacing: 1rpx;
  color: #04140b;
}
.layout-seg {
  display: flex;
  gap: 10rpx;
}
.seg-btn {
  flex: 1;
  height: 64rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: 18rpx;
  background: rgba(255, 255, 255, 0.055);
  border: 1rpx solid rgba(255, 255, 255, 0.09);
  box-sizing: border-box;
  transition: background 0.16s ease, border-color 0.16s ease;
}
.seg-btn:active { opacity: 0.82; }
.seg-btn.active {
  background: rgba(61, 220, 132, 0.13);
  border-color: rgba(61, 220, 132, 0.82);
  box-shadow: inset 0 0 0 1rpx rgba(61, 220, 132, 0.35);
}
.seg-t {
  font-size: 22rpx;
  color: rgba(255, 255, 255, 0.6);
  font-weight: 500;
}
.seg-btn.active .seg-t {
  color: #ffffff;
  font-weight: 700;
}
.order-list {
  display: flex;
  flex-direction: column;
  gap: 8rpx;
}
.order-item {
  display: flex;
  align-items: center;
  gap: 12rpx;
  padding: 8rpx 12rpx 8rpx 16rpx;
  border-radius: 18rpx;
  background: rgba(255, 255, 255, 0.055);
  border: 1rpx solid rgba(255, 255, 255, 0.09);
}
.order-icon {
  width: 32rpx;
  height: 32rpx;
  filter: brightness(0) invert(1);
  opacity: 0.86;
  flex: none;
}
.order-name {
  flex: 1;
  font-size: 23rpx;
  font-weight: 500;
  color: rgba(255, 255, 255, 0.92);
}
.order-arrow {
  width: 48rpx;
  height: 48rpx;
  border-radius: 50%;
  display: flex;
  align-items: center;
  justify-content: center;
  background: rgba(255, 255, 255, 0.08);
  border: 1rpx solid rgba(255, 255, 255, 0.1);
  box-sizing: border-box;
  flex: none;
}
.order-arrow:active { background: rgba(61, 220, 132, 0.2); }
.order-arrow.disabled {
  opacity: 0.22;
  pointer-events: none;
}
.order-arrow-t {
  font-size: 22rpx;
  line-height: 1;
  color: #ffffff;
  font-weight: 600;
}
.ctrl-dlg-actions {
  display: flex;
  align-items: center;
  gap: 12rpx;
  margin-top: 24rpx;
}
.ctrl-reset {
  flex: 0 0 190rpx;
  height: 76rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: 999rpx;
  background: rgba(255, 255, 255, 0.075);
  border: 1rpx solid rgba(255, 255, 255, 0.11);
  box-sizing: border-box;
}
.ctrl-reset:active { opacity: 0.8; }
.ctrl-reset-t {
  font-size: 24rpx;
  font-weight: 500;
  color: rgba(255, 255, 255, 0.76);
}
.ctrl-done {
  flex: 1;
  margin-top: 0;
}
@keyframes dlg-pop {
  from { opacity: 0; transform: scale(0.92); }
  to { opacity: 1; transform: scale(1); }
}
.ad-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding-bottom: 6rpx;
}
.ad-title-row {
  display: flex;
  align-items: center;
  gap: 10rpx;
}
.ad-badge {
  width: 42rpx;
  height: 42rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: 50%;
  background: var(--glass-weak, rgba(255, 255, 255, 0.06));
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.1));
  transition: all 0.3s ease;
}
.ad-badge.on {
  background: rgba(var(--accent-rgb), 0.18);
  border-color: rgba(var(--accent-rgb), 0.6);
  box-shadow: 0 0 14rpx rgba(var(--accent-rgb), 0.4);
}
.ad-ico {
  font-size: 24rpx;
  line-height: 1;
  color: var(--text-dim, rgba(233, 237, 243, 0.45));
  transition: all 0.3s ease;
}
.ad-badge.on .ad-ico {
  color: var(--accent);
  text-shadow: 0 0 10rpx rgba(var(--accent-rgb), 0.8);
}
.ad-title {
  font-size: 30rpx;
  font-weight: 600;
  letter-spacing: 1rpx;
  color: var(--text, #e9edf3);
}
.ad-close {
  width: 48rpx;
  height: 48rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: 50%;
  background: var(--glass-weak, rgba(255, 255, 255, 0.05));
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.08));
}
.ad-close-t {
  font-size: 20rpx;
  color: var(--text-muted, rgba(233, 237, 243, 0.55));
}

.ad-body {
  display: flex;
  align-items: stretch;
  gap: 18rpx;
  margin-top: 10rpx;
}

.ad-fb {
  width: 224rpx;
  flex-shrink: 0;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  padding: 14rpx 14rpx 10rpx;
  border-radius: 22rpx;
  background: var(--glass-weak, rgba(255, 255, 255, 0.045));
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.08));
}
.ad-fb-temp {
  flex: 2;
  min-height: 0;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 2rpx;
}
.ad-fb-num {
  font-size: 74rpx;
  font-weight: 700;
  line-height: 1;
  letter-spacing: -1rpx;
  color: var(--text, #ffffff);
  text-shadow: 0 2rpx 12rpx rgba(var(--accent-rgb), 0.35);
}
.ad-fb-unit {
  font-size: 20rpx;
  color: var(--text-muted, rgba(233, 237, 243, 0.6));
}

.ad-fb-bot {
  flex: 1;
  min-height: 0;
  width: 100%;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 6rpx;
}
.ad-fb-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 6rpx 0;
  border-top: 1rpx solid rgba(255, 255, 255, 0.05);
}
.ad-fb-row:first-child { border-top: none; }
.ad-fb-lb {
  font-size: 19rpx;
  color: var(--text-dim, rgba(233, 237, 243, 0.45));
}
.ad-fb-val {
  font-size: 22rpx;
  font-weight: 600;
  color: var(--text-soft, rgba(233, 237, 243, 0.9));
}
.ad-fb-val.on { color: var(--ok); }
.ad-fb-val.auto { font-size: 19rpx; color: var(--accent); }

.ad-fb-ac {
  font-size: 15rpx;
  line-height: 1;
  letter-spacing: 1rpx;
  padding: 2rpx 10rpx;
  border-radius: 999rpx;
  color: var(--ok);
  background: rgba(var(--ok-rgb), 0.16);
  border: 1rpx solid rgba(var(--ok-rgb), 0.45);
  opacity: 0;
  transition: opacity 0.2s ease;
}
.ad-fb-ac.on { opacity: 1; }

.ad-ctl {
  flex: 1;
  min-width: 0;
  display: flex;
  flex-direction: column;
  gap: 8rpx;
}
.ad-c-row {
  flex: 1;
  min-height: 62rpx;
  display: flex;
  align-items: center;
  gap: 8rpx;
}
.ad-c-lb {
  width: 46rpx;
  flex-shrink: 0;
  font-size: 19rpx;
  letter-spacing: 0.5rpx;
  color: var(--text-dim, rgba(233, 237, 243, 0.45));
}
.ad-c-grp {
  flex: 1;
  min-width: 0;
  display: flex;
  gap: 8rpx;
}
.ad-key {
  flex: 1;
  min-width: 0;
  min-height: 62rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: 16rpx;
  background: var(--glass, rgba(255, 255, 255, 0.06));
  border: var(--btn-line, 1rpx solid var(--line, rgba(255, 255, 255, 0.1)));
  transition: background 0.15s ease, transform 0.1s ease;
}
.ad-key:active { transform: scale(0.94); background: var(--glass-strong, rgba(255, 255, 255, 0.13)); }
.ad-key.disabled { opacity: 0.3; pointer-events: none; }
.ad-key.on {
  background: var(--accent-grad, var(--accent));
  border-color: rgba(var(--accent-rgb), 0.6);
  box-shadow: 0 4rpx 14rpx rgba(var(--accent-rgb), 0.32);
}
.ad-key-s {
  font-size: 32rpx;
  font-weight: 600;
  line-height: 1;
  color: var(--text, #ffffff);
}
.ad-key-t {
  font-size: 21rpx;
  font-weight: 600;
  color: var(--text-soft, rgba(233, 237, 243, 0.9));
}
.ad-key.on .ad-key-t,
.ad-key.on .ad-key-s { color: var(--on-accent, #0b0f14); }
.ad-desc {
  display: block;
  margin-top: 18rpx;
  text-align: center;
  font-size: 20rpx;
  color: var(--text-dim, rgba(233, 237, 243, 0.4));
}

.foot {
  position: relative;
  z-index: 1;
  flex: 6.3;
  min-width: 0;
  display: flex;
  flex-direction: column;
  gap: 8rpx;
  justify-content: space-between;
}
.foot-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 10rpx 12rpx;
  background: var(--glass-grad, linear-gradient(160deg, rgba(255, 255, 255, 0.05) 0%, rgba(255, 255, 255, 0.02) 100%));
  border: var(--btn-line, 1rpx solid var(--line-weak, rgba(255, 255, 255, 0.06)));
  border-radius: var(--btn-radius-sm, 18rpx);
  box-shadow: var(--btn-shadow, var(--card-shadow, none));
  box-sizing: border-box;
  transition: all 0.15s ease;
  flex: 1;
  min-height: 0;
}
.foot-row:active { transform: scale(0.98); background: var(--glass-hi, rgba(255, 255, 255, 0.08)); }
.fi-dot {
  width: 8rpx;
  height: 8rpx;
  border-radius: 50%;
  margin-right: 8rpx;
  flex-shrink: 0;
}
.dot-blue { background: var(--accent); box-shadow: 0 0 8rpx rgba(var(--accent-rgb), 0.6); }
.dot-purple { background: var(--accent2); box-shadow: 0 0 8rpx rgba(var(--accent2-rgb), 0.6); }
.dot-amber { background: var(--amber, #ffb020); box-shadow: 0 0 8rpx rgba(var(--amber-rgb, 255, 176, 32), 0.6); }
.foot-row.inflight { opacity: 0.55; pointer-events: none; }
.fi-t {
  flex: 1;
  font-size: 20rpx;
  font-weight: 500;
  letter-spacing: 0.3rpx;
  color: var(--text-soft, rgba(233, 237, 243, 0.88));
}
.fi-val {
  margin-right: 4rpx;
  font-size: 20rpx;
  font-weight: 600;
  color: var(--text-dim, rgba(255, 255, 255, 0.38));
  white-space: nowrap;
}
.fi-val.on { color: var(--accent); text-shadow: 0 0 10rpx rgba(var(--accent-rgb), 0.45); }
.fi-arrow {
  font-size: 24rpx;
  color: var(--text-dim, rgba(255, 255, 255, 0.35));
}

.dot-switch {
  width: 30rpx;
  height: 30rpx;
  border-radius: 50%;
  background: var(--glass-strong, rgba(255, 255, 255, 0.12));
  border: 1rpx solid var(--line-strong, rgba(255, 255, 255, 0.18));
  transition: all 0.2s ease;
  flex-shrink: 0;
}
.dot-switch.on {
  background: var(--accent);
  border-color: transparent;
  box-shadow: 0 0 12rpx rgba(var(--accent-rgb), 0.75);
}

.bottom-safe { flex: none; height: 0; }

.modal-mask {
  position: fixed;
  z-index: 9999;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  display: flex;
  align-items: center;
  justify-content: center;
  background: var(--mask, rgba(4, 7, 18, 0.68));
  backdrop-filter: blur(12rpx);
  animation: maskIn 0.18s ease-out;
}
.modal-card {
  width: 560rpx;
  padding: 44rpx 40rpx 32rpx;
  box-sizing: border-box;
  display: flex;
  flex-direction: column;
  align-items: center;
  border-radius: var(--card-radius, 32rpx);
  background: linear-gradient(165deg, var(--card) 0%, var(--bg-solid) 100%);
  border: var(--btn-line, 1rpx solid var(--line, rgba(255, 255, 255, 0.08)));
  box-shadow: 0 30rpx 80rpx rgba(0, 0, 0, 0.55);
  animation: cardIn 0.22s cubic-bezier(0.2, 0.9, 0.3, 1.2);
}
.modal-icon {
  width: 88rpx;
  height: 88rpx;
  margin-bottom: 24rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: 50%;
  background: linear-gradient(135deg, var(--accent), var(--accent2));
  box-shadow: 0 10rpx 30rpx rgba(var(--accent-rgb), 0.45);
}
.modal-icon-t {
  font-size: 44rpx;
  font-weight: 700;
  color: var(--on-accent, #ffffff);
  line-height: 1;
}
.modal-title {
  font-size: 32rpx;
  font-weight: 600;
  color: var(--text, #e9edf3);
  letter-spacing: 1rpx;
}
.modal-msg {
  margin-top: 14rpx;
  font-size: 26rpx;
  line-height: 1.5;
  color: var(--text-muted, rgba(233, 237, 243, 0.6));
  text-align: center;
}
.modal-actions {
  display: flex;
  width: 100%;
  gap: 20rpx;
  margin-top: 40rpx;
}
.modal-btn {
  flex: 1;
  height: 80rpx;
  line-height: 80rpx;
  text-align: center;
  border: var(--btn-line, 0);
  border-radius: var(--btn-radius, 22rpx);
  font-size: 28rpx;
  font-weight: 600;
  transition: transform 0.12s ease;
}
.modal-btn:active { transform: scale(0.97); }
.modal-btn.cancel {
  background: var(--glass-hi, rgba(255, 255, 255, 0.08));
  color: var(--text-muted, #9aa4b6);
}
.modal-btn.ok {
  color: var(--on-accent, #ffffff);
  background: linear-gradient(135deg, var(--accent), var(--accent2));
  box-shadow: 0 12rpx 30rpx rgba(var(--accent-rgb), 0.35);
}

.auto-time-card {
  width: 660rpx;
  max-width: 92vw;
  max-height: 86vh;
  padding: 34rpx 30rpx 28rpx;
  box-sizing: border-box;
  display: flex;
  flex-direction: column;
  border-radius: var(--card-radius, 32rpx);
  background: var(--card, #1b212c);
  border: var(--btn-line, 1rpx solid var(--line, rgba(255, 255, 255, 0.08)));
  box-shadow: 0 30rpx 80rpx rgba(0, 0, 0, 0.55);
  animation: cardIn 0.22s cubic-bezier(0.2, 0.9, 0.3, 1.2);
}
.atm-head {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 16rpx;
}
.atm-head-txt { display: flex; flex-direction: column; gap: 6rpx; }
.atm-title {
  font-size: 34rpx;
  font-weight: 700;
  color: var(--text, #e9edf3);
  letter-spacing: 1rpx;
}
.atm-sub {
  font-size: 22rpx;
  color: var(--text-muted, rgba(233, 237, 243, 0.58));
}
.atm-close {
  width: 52rpx;
  height: 52rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
  border-radius: 50%;
  background: var(--glass-hi, rgba(255, 255, 255, 0.08));
}
.atm-close-t { font-size: 26rpx; color: var(--text-muted, rgba(233, 237, 243, 0.65)); line-height: 1; }
.atm-now {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  margin-top: 22rpx;
  padding: 16rpx 20rpx;
  border-radius: var(--btn-radius, 20rpx);
  background: var(--glass-grad, linear-gradient(160deg, rgba(255, 255, 255, 0.06) 0%, rgba(255, 255, 255, 0.02) 100%));
  border: 1rpx solid var(--line-weak, rgba(255, 255, 255, 0.06));
}
.atm-now-lb { font-size: 23rpx; color: var(--text-muted, rgba(233, 237, 243, 0.58)); }
.atm-now-val { font-size: 42rpx; font-weight: 700; color: var(--accent); line-height: 1; }
.atm-now-unit { font-size: 22rpx; font-weight: 500; color: var(--text-muted, rgba(233, 237, 243, 0.62)); }
.atm-wheel-box {
  position: relative;
  height: 380rpx;
  margin-top: 18rpx;
  border-radius: var(--btn-radius, 24rpx);
  overflow: hidden;
  background: var(--glass-grad, linear-gradient(160deg, rgba(255, 255, 255, 0.05) 0%, rgba(255, 255, 255, 0.02) 100%));
  border: 1rpx solid var(--line-weak, rgba(255, 255, 255, 0.06));
}
.atm-wheel-scroll {
  width: 100%;
  height: 380rpx;
  scroll-snap-type: y mandatory;
}
.atm-wheel-pad {
  height: 152rpx;
}
.atm-wheel-item {
  height: 76rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 8rpx;
  box-sizing: border-box;
  scroll-snap-align: center;
}
.atm-wheel-t {
  font-size: 38rpx;
  font-weight: 600;
  color: var(--text-soft, rgba(233, 237, 243, 0.86));
  line-height: 1;
}
.atm-wheel-unit {
  font-size: 22rpx;
  color: var(--text-muted, rgba(233, 237, 243, 0.55));
  line-height: 1;
}
.atm-wheel-fade {
  position: absolute;
  left: 0;
  right: 0;
  height: 72rpx;
  pointer-events: none;
  z-index: 2;
}
.atm-wheel-fade.top {
  top: 0;
  background: linear-gradient(to bottom, var(--card, #1b212c), rgba(0, 0, 0, 0));
}
.atm-wheel-fade.bottom {
  bottom: 0;
  background: linear-gradient(to top, var(--card, #1b212c), rgba(0, 0, 0, 0));
}
.atm-wheel-indicator {
  position: absolute;
  left: 18rpx;
  right: 18rpx;
  top: 50%;
  height: 76rpx;
  transform: translateY(-50%);
  border-top: 1rpx solid rgba(var(--accent-rgb), 0.55);
  border-bottom: 1rpx solid rgba(var(--accent-rgb), 0.55);
  background: rgba(var(--accent-rgb), 0.08);
  border-radius: 16rpx;
  pointer-events: none;
  z-index: 3;
}
.atm-hint {
  margin-top: 14rpx;
  text-align: center;
  font-size: 21rpx;
  color: var(--text-dim, rgba(233, 237, 243, 0.45));
  letter-spacing: 1rpx;
}
.atm-actions {
  display: flex;
  gap: 18rpx;
  margin-top: 20rpx;
}
.atm-btn {
  height: 82rpx;
  line-height: 82rpx;
  text-align: center;
  border-radius: var(--btn-radius, 22rpx);
  font-size: 28rpx;
  font-weight: 600;
  transition: transform 0.12s ease;
}
.atm-btn:active { transform: scale(0.97); }
.atm-btn.off {
  flex: 0 0 30%;
  background: var(--glass-hi, rgba(255, 255, 255, 0.08));
  color: var(--text-muted, #9aa4b6);
}
.atm-btn.ok {
  flex: 1;
  color: var(--on-accent, #ffffff);
  background: linear-gradient(135deg, var(--accent), var(--accent2));
  box-shadow: 0 12rpx 30rpx rgba(var(--accent-rgb), 0.35);
}
@keyframes maskIn {
  from { opacity: 0; }
  to { opacity: 1; }
}
@keyframes cardIn {
  from { opacity: 0; transform: translateY(24rpx) scale(0.94); }
  to { opacity: 1; transform: translateY(0) scale(1); }
}

.theme-cyber .ac-head {
  border-bottom: 1rpx solid rgba(var(--accent-rgb), 0.25);
  padding-bottom: 10rpx;
}
.theme-cyber .ac-title { letter-spacing: 4rpx; }
.theme-cyber .ac-t-num {
  font-family: "Bahnschrift", "DIN Alternate", monospace;
  letter-spacing: 2rpx;
}
.theme-cyber .ac-key {
  border-radius: 0;
  background: transparent;
  border: 1rpx solid rgba(var(--accent-rgb), 0.4);
}
.theme-cyber .ac-key-t { letter-spacing: 3rpx; }
.theme-cyber .ac-more {
  justify-content: center;
  height: 50rpx;
  margin-top: 10rpx;
  border-radius: 0;
  border: 1rpx solid rgba(var(--accent-rgb), 0.3);
}
.theme-cyber .ac-more-arrow { display: none; }
.theme-cyber .foot-row { border-left: 4rpx solid rgba(var(--accent-rgb), 0.5); }
.theme-cyber .ad-key,
.theme-cyber .ad-fb { border-radius: 0; }
.theme-cyber .ad-c-lb { letter-spacing: 3rpx; }

.theme-aurora .ac-t-num { font-size: 60rpx; font-weight: 600; }
.theme-aurora .ac-more {
  justify-content: center;
  height: 46rpx;
  margin-top: 8rpx;
  border-top: none;
  border-radius: 999rpx;
  background: var(--glass, rgba(255, 255, 255, 0.05));
}
.theme-aurora .ac-more-arrow { display: none; }

.theme-ember .ac-key {
  border-radius: 8rpx;
  background: var(--glass-strong, rgba(255, 255, 255, 0.12));
}
.theme-ember .ac-key-t { font-weight: 700; letter-spacing: 1rpx; }
.theme-ember .ac-t-num { font-style: italic; }
.theme-ember .ac-more {
  justify-content: center;
  height: 48rpx;
  margin-top: 8rpx;
  padding: 0 16rpx;
  border-top: none;
  border-radius: 10rpx;
  background: rgba(var(--accent-rgb), 0.16);
}
.theme-ember .ac-more-arrow { display: none; }

.theme-graphite .ac-ctl {
  padding-left: 12rpx;
  border-left: 1rpx solid var(--line-strong, rgba(255, 255, 255, 0.18));
}
.theme-graphite .ac-key {
  border: none;
  border-radius: 0;
  border-bottom: 2rpx solid var(--line-strong, rgba(255, 255, 255, 0.18));
  background: transparent;
}
.theme-graphite .ac-key.on {
  background: transparent;
  border-bottom-color: var(--ok);
  box-shadow: none;
}
.theme-graphite .ac-key.on .ac-key-t,
.theme-graphite .ac-key.on .ac-key-s { color: var(--ok); }
.theme-graphite .ac-key-t {
  letter-spacing: 2rpx;
  color: var(--text-muted, rgba(233, 237, 243, 0.6));
}
.theme-graphite .ad-c-lb { letter-spacing: 2rpx; }

.theme-snow .ac-key {
  background: rgba(255, 255, 255, 0.94);
  border-color: transparent;
}
.theme-snow .ac-key-t,
.theme-snow .ac-key-s { color: #16191f; }

.theme-violet .ac-key { border-radius: 18rpx; }

.theme-cyber .ac-dlg-mask { align-items: flex-end; }
.theme-cyber .ac-dlg {
  width: 100%;
  border-radius: 0;
  padding-bottom: calc(30rpx + env(safe-area-inset-bottom));
}
.theme-cyber .ac-snow,
.theme-cyber .ad-badge { border-radius: 0; }
.theme-cyber .ac-toggle,
.theme-cyber .act-ring,
.theme-cyber .ad-key { border-radius: 0; }
.theme-cyber .fi-dot {
  width: 10rpx;
  height: 10rpx;
  border-radius: 0;
  transform: rotate(45deg);
}
.theme-cyber .sd { border-radius: 0; }
.theme-cyber .foot {
  display: grid;
  grid-template-columns: 1fr 1fr;
  grid-auto-rows: 1fr;
  gap: 10rpx;
}
.theme-cyber .foot-row { justify-content: flex-start; gap: 8rpx; }
.theme-cyber .fi-t { font-size: 24rpx; letter-spacing: 1rpx; }
.theme-cyber .fi-arrow { margin-left: auto; transform: skewX(-14deg); }

.theme-aurora .ac-dlg-mask { align-items: flex-end; }
.theme-aurora .ac-dlg {
  width: 100%;
  border-radius: 44rpx 44rpx 0 0;
  padding-bottom: calc(30rpx + env(safe-area-inset-bottom));
}
.theme-aurora .ac-card {
  background:
    radial-gradient(120% 80% at 85% 0%, rgba(var(--accent-rgb), 0.16), transparent 70%),
    var(--glass-grad, rgba(255, 255, 255, 0.05));
}
.theme-aurora .ad-key { box-shadow: 0 0 20rpx rgba(var(--accent-rgb), 0.22); }
.theme-aurora .fi-dot {
  width: 16rpx;
  height: 16rpx;
  box-shadow: 0 0 12rpx rgba(var(--accent-rgb), 0.6);
}

.theme-ember .ac-dlg { border: 2rpx solid rgba(var(--accent-rgb), 0.35); }
.theme-ember .ad-c-row { border-top: 2rpx solid rgba(var(--accent-rgb), 0.16); }
.theme-ember .ad-key { border-radius: 14rpx; }
.theme-ember .ac-snow { border-radius: 8rpx; }
.theme-ember .fi-dot {
  width: 14rpx;
  height: 14rpx;
  border-radius: 3rpx;
}

.theme-graphite .ac-dlg {
  width: 700rpx;
  border-radius: 0;
}
.theme-graphite .ad-c-row { padding: 0 16rpx; }
.theme-graphite .ac-snow,
.theme-graphite .ad-badge { border-radius: 2rpx; }
.theme-graphite .ac-toggle,
.theme-graphite .act-ring,
.theme-graphite .ad-key { border-radius: 3rpx; }
.theme-graphite .sd { border-radius: 3rpx; }
.theme-graphite .fi-dot {
  width: 22rpx;
  height: 4rpx;
  border-radius: 1rpx;
}

.theme-snow .ac-snow,
.theme-snow .ad-badge {
  box-shadow: inset 0 0 0 1rpx rgba(255, 255, 255, 0.35);
}
.theme-snow .fi-dot { box-shadow: 0 0 0 2rpx rgba(255, 255, 255, 0.55); }
.theme-snow .ac-dlg { box-shadow: 0 20rpx 60rpx rgba(0, 0, 0, 0.5); }

.theme-violet .fi-dot {
  width: 16rpx;
  height: 16rpx;
  box-shadow: 0 0 0 3rpx #ffffff;
}
.theme-violet .ac-snow,
.theme-violet .ad-badge { box-shadow: 0 0 0 3rpx #ffffff; }

.theme-graphite .fi-dot,
.theme-ember .fi-dot,
.theme-aurora .fi-dot,
.theme-snow .fi-dot,
.theme-violet .fi-dot {
  width: 22rpx;
  height: 22rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  background: transparent;
  box-shadow: none;
}
.theme-graphite .fi-dot::after { content: "▬"; font-size: 18rpx; line-height: 1; }
.theme-graphite .dot-blue::after { color: var(--accent); }
.theme-graphite .dot-purple::after { color: var(--accent2); }
.theme-graphite .ad-c-row:nth-child(even) { background: var(--glass-weak, rgba(255, 255, 255, 0.04)); }

.theme-ember .fi-dot::after { content: "▲"; font-size: 16rpx; line-height: 1; }
.theme-ember .dot-blue::after { color: var(--accent); }
.theme-ember .dot-purple::after { color: var(--accent2); }
.theme-ember .foot-row {
  clip-path: polygon(0 0, calc(100% - 14rpx) 0, 100% 14rpx, 100% 100%, 0 100%);
}

.theme-aurora .fi-dot::after { content: "◉"; font-size: 18rpx; line-height: 1; }
.theme-aurora .dot-blue::after { color: var(--accent); text-shadow: 0 0 10rpx rgba(var(--accent-rgb), 0.8); }
.theme-aurora .dot-purple::after { color: var(--accent2); text-shadow: 0 0 10rpx rgba(var(--accent2-rgb), 0.8); }
.theme-aurora .ac-dlg::before {
  content: "";
  display: block;
  width: 80rpx;
  height: 8rpx;
  margin: 0 auto 14rpx;
  border-radius: 999rpx;
  background: var(--line-strong, rgba(255, 255, 255, 0.18));
}
.theme-aurora .ac-key {
  border-radius: 999rpx;
  background: transparent;
  border: 1rpx solid rgba(var(--accent-rgb), 0.35);
}
.theme-aurora .ac-key.on {
  background: rgba(var(--ok-rgb), 0.16);
  border-color: rgba(var(--ok-rgb), 0.55);
}

.theme-snow .fi-dot::after { content: "○"; font-size: 20rpx; line-height: 1; }
.theme-snow .dot-blue::after { color: var(--text-soft, rgba(233, 237, 243, 0.9)); }
.theme-snow .dot-purple::after { color: var(--text-muted, rgba(233, 237, 243, 0.6)); }
.theme-snow .ac-key {
  background: transparent;
  border: 1rpx solid rgba(255, 255, 255, 0.28);
}
.theme-snow .ac-key-t,
.theme-snow .ac-key-s { color: var(--text, #ffffff); }

.theme-violet .fi-dot::after { content: "✦"; font-size: 18rpx; line-height: 1; }
.theme-violet .dot-blue::after { color: var(--accent); text-shadow: 0 1rpx 0 #ffffff, 1rpx 0 0 #ffffff, -1rpx 0 0 #ffffff, 0 -1rpx 0 #ffffff; }
.theme-violet .dot-purple::after { color: var(--accent2); text-shadow: 0 1rpx 0 #ffffff, 1rpx 0 0 #ffffff, -1rpx 0 0 #ffffff, 0 -1rpx 0 #ffffff; }

.theme-cyber .ac-dlg::before {
  content: "";
  display: block;
  width: 80rpx;
  height: 6rpx;
  margin: 0 auto 14rpx;
  background: rgba(var(--accent-rgb), 0.45);
}
.theme-cyber .ac-fb-temp {
  flex-direction: column;
  align-items: flex-start;
  gap: 2rpx;
}
.theme-cyber .ac-t-unit { font-size: 18rpx; letter-spacing: 3rpx; }
.theme-cyber .fi-dot {
  width: 22rpx;
  height: 22rpx;
  background: transparent;
  box-shadow: none;
  border-radius: 0;
  display: flex;
  align-items: center;
  justify-content: center;
}
.theme-cyber .fi-dot::after { content: "◈"; font-size: 16rpx; line-height: 1; }
.theme-cyber .dot-blue::after { color: var(--accent); }
.theme-cyber .dot-purple::after { color: var(--accent2); }
.theme-cyber .fi-dot { transform: none; }

.theme-obsidian .fi-dot {
  width: 10rpx;
  height: 10rpx;
  border-radius: 50%;
  background: rgba(190, 204, 222, 0.65);
  box-shadow: none;
}
.theme-obsidian .dot-blue { background: #4f8cff; }
.theme-obsidian .dot-purple { background: #8ea4c4; }
.theme-obsidian .dot-amber { background: #f2aa4a; }

.theme-cyber .hero { border-radius: 0; }
.theme-cyber .hero-status .hs-pill,
.theme-cyber .hero-status .hs-engine.running,
.theme-cyber .hero-status .hs-engine.starting,
.theme-cyber .hero-status .hs-engine.failed { border-radius: 0; }
.theme-cyber .grid {
  grid-template-columns: repeat(4, 1fr);
  grid-template-rows: 1fr;
  gap: 8rpx;
}
.theme-cyber .gcard {
  border-radius: 0;
  background: transparent;
  border: 1rpx solid rgba(var(--accent-rgb), 0.28);
  gap: 6rpx;
}
.theme-cyber .gcard.g-lock,
.theme-cyber .gcard.g-unlock,
.theme-cyber .gcard.g-engine,
.theme-cyber .gcard.g-ble { background: transparent; }
.theme-cyber .gicon {
  width: 36rpx;
  height: 36rpx;
  filter: brightness(0) invert(1) sepia(1) hue-rotate(120deg) saturate(3) brightness(1.05);
  opacity: 1;
}
.theme-cyber .glabel {
  font-size: 17rpx;
  letter-spacing: 1rpx;
  color: var(--text-muted);
}

.theme-aurora .hero { border-radius: 44rpx; }
.theme-aurora .gcard {
  border-radius: 40rpx;
  background: var(--glass-grad, rgba(255, 255, 255, 0.05));
  border: 1rpx solid rgba(var(--accent-rgb), 0.16);
  box-shadow: 0 10rpx 30rpx rgba(0, 0, 0, 0.25);
}
.theme-aurora .gicon { width: 42rpx; height: 42rpx; }

.theme-ember .gcard {
  border-radius: 0;
  clip-path: polygon(0 0, 100% 0, 100% calc(100% - 18rpx), calc(100% - 18rpx) 100%, 0 100%);
  border: 2rpx solid rgba(var(--accent-rgb), 0.28);
}
.theme-ember .gicon {
  width: 52rpx;
  height: 52rpx;
  filter: brightness(0) invert(1) sepia(1) saturate(3) hue-rotate(-25deg) brightness(1.05);
}
.theme-ember .glabel { letter-spacing: 2rpx; font-weight: 700; }

.theme-graphite .grid {
  grid-template-columns: repeat(4, 1fr);
  grid-template-rows: 1fr;
  gap: 8rpx;
}
.theme-graphite .gcard {
  border-radius: 4rpx;
  background: var(--glass-weak, rgba(255, 255, 255, 0.05));
  border: 1rpx solid var(--line, rgba(255, 255, 255, 0.1));
  gap: 6rpx;
}
.theme-graphite .gcard.g-lock,
.theme-graphite .gcard.g-unlock,
.theme-graphite .gcard.g-engine,
.theme-graphite .gcard.g-ble { background: var(--glass-weak, rgba(255, 255, 255, 0.05)); }
.theme-graphite .gicon {
  width: 34rpx;
  height: 34rpx;
  filter: brightness(0) invert(0.78);
}
.theme-graphite .glabel { font-size: 16rpx; letter-spacing: 2rpx; color: var(--text-muted); }

.theme-snow .gcard {
  flex-direction: row;
  justify-content: flex-start;
  gap: 16rpx;
  padding: 0 28rpx;
  border-radius: 0;
  background: transparent;
  border: none;
  border-bottom: 1rpx solid var(--line, rgba(255, 255, 255, 0.12));
}
.theme-snow .gcard.g-lock,
.theme-snow .gcard.g-unlock,
.theme-snow .gcard.g-engine,
.theme-snow .gcard.g-ble { background: transparent; }
.theme-snow .gicon { width: 48rpx; height: 48rpx; }
.theme-snow .glabel { font-size: 25rpx; letter-spacing: 1rpx; }

.theme-violet .gcard {
  border: 4rpx solid #ffffff;
  box-shadow: 0 6rpx 0 rgba(91, 60, 120, 0.18), 0 12rpx 22rpx rgba(91, 60, 120, 0.14);
}

.theme-cyber .hero { flex: 4.3 1 0; }
.theme-cyber .grid {
  flex: 0.8 1 0;
  grid-template-columns: repeat(4, 1fr);
  grid-template-rows: 1fr;
  gap: 6rpx;
}
.theme-cyber .gcard {
  flex-direction: row;
  gap: 6rpx;
  padding: 0 8rpx;
}
.theme-cyber .gicon { width: 28rpx; height: 28rpx; }
.theme-cyber .glabel { font-size: 16rpx; }
.theme-cyber .ac-foot-row {
  flex: 3.1 1 0;
  flex-direction: column;
  gap: 8rpx;
}
.theme-cyber .ac-card {
  flex: 1 1 auto;
  padding: 10rpx 12rpx 8rpx;
}
.theme-cyber .ac-t-num { font-size: 64rpx; }
.theme-cyber .ac-head { padding-bottom: 8rpx; }
.theme-cyber .ac-more { height: 44rpx; margin-top: 8rpx; }
.theme-cyber .foot {
  flex: 0 0 auto;
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 6rpx;
}
.theme-cyber .foot-row {
  justify-content: center;
  gap: 8rpx;
  min-height: 70rpx;
  padding: 10rpx 4rpx;
  border: none;
  border-top: 1rpx solid rgba(var(--accent-rgb), 0.3);
  border-radius: 0;
  background: transparent;
}
.theme-cyber .fi-arrow { display: none; }
.theme-cyber .fi-t { flex: 0 0 auto; font-size: 21rpx; letter-spacing: 1rpx; }
.theme-cyber .fi-dot { width: 20rpx; height: 20rpx; }

.theme-cyber .ac-fb,
.theme-aurora .ac-fb,
.theme-snow .ac-fb {
  width: 42%;
  padding: 8rpx 10rpx;
}
.theme-cyber .ac-t-num,
.theme-aurora .ac-t-num,
.theme-snow .ac-t-num { font-size: 76rpx; }
.theme-cyber .ac-fb-lv,
.theme-aurora .ac-fb-lv,
.theme-snow .ac-fb-lv { font-size: 30rpx; }
.theme-cyber .ac-fb-lv.auto,
.theme-aurora .ac-fb-lv.auto,
.theme-snow .ac-fb-lv.auto { font-size: 21rpx; }
.theme-cyber .ac-key-s,
.theme-aurora .ac-key-s,
.theme-snow .ac-key-s { font-size: 36rpx; }
.theme-cyber .ac-key-t,
.theme-aurora .ac-key-t,
.theme-snow .ac-key-t { font-size: 21rpx; }

.theme-aurora .hero { order: 1; flex: 3.35 1 0; }
.theme-aurora .ac-foot-row { display: contents; }
.theme-aurora .ac-card {
  order: 2;
  flex: 3.1 1 0;
  margin-bottom: 8rpx;
}
.theme-aurora .grid {
  order: 3;
  flex: 1.75 1 0;
}
.theme-aurora .foot {
  order: 4;
  flex: 0 0 auto;
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 6rpx;
}
.theme-aurora .foot-row { justify-content: center; gap: 4rpx; }
.theme-aurora .fi-arrow { display: none; }
.theme-aurora .fi-t { flex: 0 0 auto; font-size: 18rpx; }

.theme-ember .hero { flex: 4 1 0; }
.theme-ember .grid {
  flex: 2.05 1 0;
  grid-template-columns: repeat(3, 1fr);
  grid-template-rows: 1.15fr 0.85fr;
}
.theme-ember .gcard {
  align-items: flex-start;
  justify-content: space-between;
  padding: 10rpx 14rpx;
}
.theme-ember .g-ble {
  grid-column: 1 / -1;
  flex-direction: row;
  align-items: center;
  justify-content: center;
  gap: 14rpx;
}

.theme-graphite .hero { flex: 3.9 1 0; }
.theme-graphite .grid { flex: 1.9 1 0; }
.theme-graphite .gcard {
  align-items: flex-start;
  justify-content: space-between;
  padding: 14rpx 18rpx;
}

.theme-snow .hero { flex: 4.2 1 0; }
.theme-snow .ac-foot-row {
  flex: 2.5 1 0;
  flex-direction: column;
  gap: 8rpx;
}
.theme-snow .ac-card { flex: 1 1 auto; }
.theme-snow .grid {
  order: 3;
  flex: 3.4 1 0;
  grid-template-columns: 1fr;
  grid-template-rows: repeat(4, 1fr);
  gap: 0;
}
.theme-snow .foot {
  flex: 0 0 auto;
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 6rpx;
}
.theme-snow .foot-row { justify-content: center; padding: 6rpx 4rpx; }
.theme-snow .fi-arrow { display: none; }
.theme-snow .fi-t { flex: 0 0 auto; font-size: 18rpx; }

/* 主页四键：触发/执行/冷却期间明显高亮，命中瞬间加强闪光反馈 */
.gcard.interlock {
  opacity: 0.32;
  filter: grayscale(0.6) saturate(0.5);
  pointer-events: none;
}
.gcard.hit {
  pointer-events: none;
  transform: scale(0.93);
  transition: transform 0.12s ease, background 0.12s ease, box-shadow 0.12s ease;
}
.gcard.inflight .glabel,
.gcard.cooling .glabel,
.gcard.hit .glabel {
  color: #ffffff;
  font-weight: 700;
  text-shadow: 0 2rpx 8rpx rgba(0, 0, 0, 0.35);
}
.gcard.hit .gicon {
  opacity: 1;
  transform: scale(1.22);
  filter: brightness(0) invert(1) drop-shadow(0 0 12rpx rgba(255, 255, 255, 0.95));
}

.gcard.g-lock.inflight,
.gcard.g-lock.cooling {
  background: linear-gradient(160deg, rgba(var(--accent-rgb), 0.58) 0%, rgba(var(--accent-rgb), 0.3) 100%);
  border: 2rpx solid rgba(var(--accent-rgb), 0.95);
  box-shadow: 0 0 24rpx rgba(var(--accent-rgb), 0.5), inset 0 0 0 1rpx rgba(255, 255, 255, 0.18);
}
.gcard.g-lock.hit {
  background: linear-gradient(160deg, rgba(var(--accent-rgb), 1) 0%, rgba(var(--accent-rgb), 0.72) 100%);
  border: 2rpx solid #ffffff;
  box-shadow: 0 0 38rpx rgba(var(--accent-rgb), 0.95), inset 0 0 0 2rpx rgba(255, 255, 255, 0.45);
}

.gcard.g-unlock.inflight,
.gcard.g-unlock.cooling {
  background: linear-gradient(160deg, rgba(var(--ok-rgb), 0.58) 0%, rgba(var(--ok-rgb), 0.3) 100%);
  border: 2rpx solid rgba(var(--ok-rgb), 0.95);
  box-shadow: 0 0 24rpx rgba(var(--ok-rgb), 0.5), inset 0 0 0 1rpx rgba(255, 255, 255, 0.18);
}
.gcard.g-unlock.hit {
  background: linear-gradient(160deg, rgba(var(--ok-rgb), 1) 0%, rgba(var(--ok-rgb), 0.72) 100%);
  border: 2rpx solid #ffffff;
  box-shadow: 0 0 38rpx rgba(var(--ok-rgb), 0.95), inset 0 0 0 2rpx rgba(255, 255, 255, 0.45);
}

.gcard.g-engine.inflight,
.gcard.g-engine.cooling {
  background: linear-gradient(160deg, rgba(var(--amber-rgb), 0.62) 0%, rgba(var(--amber-rgb), 0.32) 100%);
  border: 2rpx solid rgba(var(--amber-rgb), 0.95);
  box-shadow: 0 0 24rpx rgba(var(--amber-rgb), 0.5), inset 0 0 0 1rpx rgba(255, 255, 255, 0.18);
}
.gcard.g-engine.hit {
  background: linear-gradient(160deg, rgba(var(--amber-rgb), 1) 0%, rgba(var(--amber-rgb), 0.72) 100%);
  border: 2rpx solid #ffffff;
  box-shadow: 0 0 38rpx rgba(var(--amber-rgb), 0.95), inset 0 0 0 2rpx rgba(255, 255, 255, 0.45);
}

.gcard.g-trunk.inflight,
.gcard.g-trunk.cooling {
  background: linear-gradient(160deg, rgba(var(--warn-rgb, 255, 159, 67), 0.62) 0%, rgba(var(--warn-rgb, 255, 159, 67), 0.32) 100%);
  border: 2rpx solid rgba(var(--warn-rgb, 255, 159, 67), 0.95);
  box-shadow: 0 0 24rpx rgba(var(--warn-rgb, 255, 159, 67), 0.5), inset 0 0 0 1rpx rgba(255, 255, 255, 0.18);
}
.gcard.g-trunk.hit {
  background: linear-gradient(160deg, rgba(var(--warn-rgb, 255, 159, 67), 1) 0%, rgba(var(--warn-rgb, 255, 159, 67), 0.72) 100%);
  border: 2rpx solid #ffffff;
  box-shadow: 0 0 38rpx rgba(var(--warn-rgb, 255, 159, 67), 0.95), inset 0 0 0 2rpx rgba(255, 255, 255, 0.45);
}

/* 车辆控制模块化布局：统一覆盖各主题的固定网格结构，仅保留主题配色装饰 */
.theme-aurora .ctrl-bar,
.theme-snow .ctrl-bar { order: 3; }
.grid.ctrl-cols-2 {
  grid-template-columns: 1fr 1fr;
  grid-template-rows: 1fr 1fr;
  gap: 10rpx;
  height: auto;
}
.grid.ctrl-cols-4 {
  grid-template-columns: repeat(4, 1fr);
  grid-template-rows: 1fr;
  gap: 10rpx;
  height: auto;
}
.grid .gcard {
  align-items: center;
  justify-content: center;
  padding: var(--gpad, 6rpx);
  gap: var(--ggap, 8rpx);
}
.grid .gicon {
  width: var(--gicon, 46rpx);
  height: var(--gicon, 46rpx);
}
.grid.ctrl-icon-only .gicon {
  width: calc(var(--gicon) + 12rpx);
  height: calc(var(--gicon) + 12rpx);
}
.grid .glabel {
  font-size: var(--glabel, 22rpx);
}

/* ================= 五套主题差异化外观 / 布局 / 按键特效 ================= */

/* ---------- 1. 黑 · 深蓝夜色（仿汉 DM-i） ---------- */
.theme-obsidian .app::before,
.theme-obsidian .app::after { display: none; }
.theme-obsidian .brand-name {
  color: #f2f6fb;
  font-weight: 600;
  letter-spacing: 0.6rpx;
  text-shadow: none;
}
.theme-obsidian .palette-btn {
  background: rgba(20, 29, 44, 0.58);
  border-color: rgba(255, 255, 255, 0.09);
  box-shadow: 0 6rpx 18rpx rgba(0, 0, 0, 0.28), inset 0 1rpx 0 rgba(255, 255, 255, 0.10);
  backdrop-filter: blur(18rpx);
}
.theme-obsidian .palette-ico {
  filter: grayscale(1) brightness(1.55);
  opacity: 0.9;
}

/* 顶部状态：仿汉 DM-i 深色半透明胶囊 */
.theme-obsidian .hs-engine {
  background: transparent;
  border-color: transparent;
  backdrop-filter: none;
  color: rgba(206, 216, 230, 0.62);
  font-weight: 500;
  padding-left: 2rpx;
}
.theme-obsidian .hs-engine.running,
.theme-obsidian .hs-engine.starting,
.theme-obsidian .hs-engine.failed {
  background: rgba(15, 21, 32, 0.62);
  border-color: rgba(255, 255, 255, 0.07);
  backdrop-filter: blur(20rpx);
  color: #f2f6fb;
  font-weight: 600;
  padding-left: 10rpx;
}
.theme-obsidian .hs-pill {
  background: rgba(15, 21, 32, 0.62);
  border-color: rgba(255, 255, 255, 0.07);
  color: rgba(226, 233, 242, 0.86);
}
.theme-obsidian .hs-lock.locked { color: #f2f6fb; }
.theme-obsidian .hs-lock.locked .hs-dot {
  background: #35d07f;
  box-shadow: 0 0 8rpx rgba(53, 208, 127, 0.55);
}
.theme-obsidian .hs-lock.unlocked .hs-dot {
  background: #f2aa4a;
  box-shadow: 0 0 8rpx rgba(242, 170, 74, 0.5);
}
.theme-obsidian .hs-lock.unlocked .hs-pill-text { color: #f2aa4a; }
.theme-obsidian .hs-update { color: rgba(190, 201, 216, 0.72); }
.theme-obsidian .sig-bars,
.theme-obsidian .sd {
  background: rgba(15, 21, 32, 0.62);
  border-color: rgba(255, 255, 255, 0.07);
  box-shadow: none;
}
.theme-obsidian .sig-bar { background: rgba(214, 224, 238, 0.28); }
.theme-obsidian .sig-bar.on {
  background: #6ea8ff;
  box-shadow: 0 0 6rpx rgba(79, 140, 255, 0.45);
}
.theme-obsidian .sd { color: rgba(160, 176, 198, 0.65); }
.theme-obsidian .sd.on {
  color: #8ab8ff;
  border-color: rgba(79, 140, 255, 0.38);
  background: rgba(42, 78, 146, 0.38);
  box-shadow: none;
}

/* 车图：深蓝夜色倒影 */
.theme-obsidian .hero-car {
  position: relative;
  z-index: 1;
  filter: var(--car-filter) drop-shadow(0 28rpx 42rpx rgba(0, 0, 0, 0.72));
}
.theme-obsidian .hero::before {
  content: "";
  position: absolute;
  z-index: 0;
  left: 6%;
  right: 6%;
  top: 16%;
  height: 62%;
  background: radial-gradient(ellipse at 50% 55%, rgba(156, 181, 214, 0.18) 0%, rgba(110, 136, 172, 0.08) 42%, rgba(10, 16, 25, 0) 72%);
  filter: blur(4rpx);
  pointer-events: none;
}
.theme-obsidian .hero::after {
  content: "";
  position: absolute;
  z-index: 0;
  left: 10%;
  right: 10%;
  bottom: 12%;
  height: 20%;
  background: radial-gradient(ellipse at 50% 50%, rgba(0, 0, 0, 0.48) 0%, rgba(0, 0, 0, 0.18) 48%, rgba(0, 0, 0, 0) 76%);
  filter: blur(12rpx);
  pointer-events: none;
}
.theme-obsidian .hm-cell {
  background: rgba(15, 21, 32, 0.52);
  border-color: rgba(255, 255, 255, 0.06);
  box-shadow: inset 0 1rpx 0 rgba(255, 255, 255, 0.05);
}

/* 布局按钮 */
.theme-obsidian .ctrl-layout-btn {
  background: rgba(15, 21, 32, 0.56);
  border-color: rgba(255, 255, 255, 0.08);
  box-shadow: none;
  backdrop-filter: blur(16rpx);
}
.theme-obsidian .ctrl-layout-ico,
.theme-obsidian .ctrl-layout-t { color: rgba(206, 216, 230, 0.72); }

/* 车辆控制卡片：统一深色玻璃 + 白色图标，取消彩色霓虹 */
.theme-obsidian .grid .gcard {
  position: relative;
  overflow: hidden;
  border-radius: 30rpx;
  border: 1rpx solid rgba(255, 255, 255, 0.085);
  background: linear-gradient(180deg, rgba(255, 255, 255, 0.055) 0%, rgba(255, 255, 255, 0.015) 100%), rgba(15, 21, 32, 0.66);
  box-shadow: 0 12rpx 28rpx rgba(0, 0, 0, 0.28), inset 0 1rpx 0 rgba(255, 255, 255, 0.09);
  backdrop-filter: blur(22rpx) saturate(1.1);
  transition: transform 0.16s ease, box-shadow 0.18s ease, background 0.18s ease, border-color 0.18s ease;
}
.theme-obsidian .grid .gcard::before {
  content: "";
  position: absolute;
  left: 0;
  top: 0;
  right: 0;
  bottom: 0;
  background: linear-gradient(180deg, rgba(255, 255, 255, 0.08) 0%, rgba(255, 255, 255, 0) 38%);
  pointer-events: none;
  z-index: 0;
}
.theme-obsidian .grid .gcard::after { display: none; }
.theme-obsidian .grid .gicon,
.theme-obsidian .grid .glabel { position: relative; z-index: 1; }
.theme-obsidian .grid .gicon {
  filter: brightness(0) invert(1);
  opacity: 0.92;
}
.theme-obsidian .grid .gicon.flash {
  opacity: 1;
  transform: scale(1.15);
  filter: brightness(0) invert(1) drop-shadow(0 0 12rpx rgba(160, 200, 255, 0.75));
}
.theme-obsidian .grid .glabel {
  color: rgba(222, 230, 240, 0.78);
  font-weight: 500;
}
.theme-obsidian .grid .gcard:active {
  transform: scale(0.96);
  background: linear-gradient(180deg, rgba(255, 255, 255, 0.09) 0%, rgba(255, 255, 255, 0.03) 100%), rgba(25, 36, 54, 0.82);
  box-shadow: 0 8rpx 22rpx rgba(0, 0, 0, 0.30), inset 0 1rpx 0 rgba(255, 255, 255, 0.12);
}
.theme-obsidian .grid .gcard.inflight,
.theme-obsidian .grid .gcard.cooling {
  background: linear-gradient(160deg, rgba(79, 140, 255, 0.58) 0%, rgba(37, 84, 178, 0.42) 100%);
  border: 2rpx solid rgba(124, 172, 255, 0.86);
  box-shadow: 0 0 22rpx rgba(79, 140, 255, 0.40), inset 0 1rpx 0 rgba(255, 255, 255, 0.18);
}
.theme-obsidian .grid .gcard.hit {
  background: linear-gradient(160deg, #5a97ff 0%, rgba(47, 106, 220, 0.88) 100%);
  border: 2rpx solid rgba(255, 255, 255, 0.90);
  box-shadow: 0 0 30rpx rgba(79, 140, 255, 0.72), inset 0 1rpx 0 rgba(255, 255, 255, 0.32);
}
.theme-obsidian .grid .gcard.inflight .glabel,
.theme-obsidian .grid .gcard.cooling .glabel,
.theme-obsidian .grid .gcard.hit .glabel {
  color: #ffffff;
  font-weight: 600;
}
.theme-obsidian .grid .gcard.hit .gicon {
  opacity: 1;
  transform: scale(1.22);
  filter: brightness(0) invert(1) drop-shadow(0 0 12rpx rgba(255, 255, 255, 0.95));
}

/* 空调卡片：深色玻璃 + 汉式亮蓝圆形按钮 */
.theme-obsidian .ac-card {
  border: 1rpx solid rgba(255, 255, 255, 0.085);
  border-radius: 32rpx;
  background: linear-gradient(180deg, rgba(255, 255, 255, 0.055) 0%, rgba(255, 255, 255, 0.015) 100%), rgba(15, 21, 32, 0.70);
  box-shadow: 0 14rpx 34rpx rgba(0, 0, 0, 0.30), inset 0 1rpx 0 rgba(255, 255, 255, 0.08);
  backdrop-filter: blur(24rpx) saturate(1.1);
}
.theme-obsidian .ac-card.on { border-color: rgba(79, 140, 255, 0.30); }
.theme-obsidian .ac-snow.on {
  background: rgba(34, 91, 196, 0.72);
  border-color: rgba(108, 163, 255, 0.62);
  box-shadow: 0 4rpx 12rpx rgba(28, 84, 190, 0.35);
}
.theme-obsidian .ac-badge {
  background: rgba(255, 255, 255, 0.045);
  border-color: rgba(255, 255, 255, 0.06);
  color: rgba(190, 201, 216, 0.66);
}
.theme-obsidian .ac-badge.on {
  color: #9cc2ff;
  border-color: rgba(79, 140, 255, 0.42);
  background: rgba(79, 140, 255, 0.16);
}
.theme-obsidian .ac-fb {
  background: rgba(255, 255, 255, 0.035);
  border-color: rgba(255, 255, 255, 0.055);
  border-radius: 18rpx;
}
.theme-obsidian .ac-t-num {
  color: #ffffff;
  text-shadow: none;
  font-weight: 700;
}
.theme-obsidian .ac-fb-lv { color: rgba(232, 238, 246, 0.92); }
.theme-obsidian .ac-fb-lv.auto { color: #8ab8ff; }
.theme-obsidian .ac-fb-ac {
  color: #9cc2ff;
  background: rgba(79, 140, 255, 0.16);
  border-color: rgba(79, 140, 255, 0.42);
}
.theme-obsidian .ac-toggle {
  background: rgba(255, 255, 255, 0.06);
  border-color: rgba(255, 255, 255, 0.09);
  box-shadow: inset 0 1rpx 0 rgba(255, 255, 255, 0.08);
}
.theme-obsidian .ac-toggle:active {
  transform: scale(0.9);
  box-shadow: 0 6rpx 16rpx rgba(28, 84, 190, 0.34), inset 0 1rpx 0 rgba(255, 255, 255, 0.18);
}
.theme-obsidian .ac-toggle.on {
  background: radial-gradient(circle at 35% 28%, #5da0ff 0%, #2f6fe6 72%);
  border-color: rgba(140, 184, 255, 0.65);
  box-shadow: 0 8rpx 20rpx rgba(28, 84, 190, 0.38), inset 0 1rpx 0 rgba(255, 255, 255, 0.28);
}
.theme-obsidian .ac-key {
  border-radius: 18rpx;
  background: rgba(255, 255, 255, 0.055);
  border-color: rgba(255, 255, 255, 0.07);
  box-shadow: inset 0 1rpx 0 rgba(255, 255, 255, 0.06);
}
.theme-obsidian .ac-key:active {
  transform: scale(0.92);
  background: rgba(255, 255, 255, 0.11);
  box-shadow: none;
}
.theme-obsidian .ac-key.on {
  background: linear-gradient(135deg, #5b9bff 0%, #2f6fe6 100%);
  border-color: rgba(135, 180, 255, 0.75);
  box-shadow: 0 4rpx 14rpx rgba(47, 111, 230, 0.32);
}
.theme-obsidian .ac-key.acc {
  background: rgba(79, 140, 255, 0.20);
  border-color: rgba(100, 160, 255, 0.55);
  box-shadow: none;
}
.theme-obsidian .ac-more {
  justify-content: center;
  height: 46rpx;
  margin-top: 8rpx;
  padding: 0 14rpx;
  border-top: none;
  border-radius: 999rpx;
  background: rgba(255, 255, 255, 0.045);
  border: 1rpx solid rgba(255, 255, 255, 0.07);
}
.theme-obsidian .ac-more-t { color: rgba(200, 212, 228, 0.72); }
.theme-obsidian .ac-more-arrow { display: none; }

/* 底部快捷入口 */
.theme-obsidian .foot-row {
  border-radius: 22rpx;
  background: linear-gradient(180deg, rgba(255, 255, 255, 0.05) 0%, rgba(255, 255, 255, 0.015) 100%), rgba(15, 21, 32, 0.64);
  border: 1rpx solid rgba(255, 255, 255, 0.08);
  box-shadow: 0 8rpx 20rpx rgba(0, 0, 0, 0.22), inset 0 1rpx 0 rgba(255, 255, 255, 0.07);
  backdrop-filter: blur(18rpx);
}
.theme-obsidian .foot-row:active {
  transform: scale(0.97);
  background: rgba(25, 36, 54, 0.82);
  box-shadow: inset 0 1rpx 0 rgba(255, 255, 255, 0.10);
}
.theme-obsidian .fi-val.on { color: #8ab8ff; text-shadow: none; }

/* 主题/布局弹窗：黑主题统一为汉式蓝强调色 */
.theme-obsidian .theme-dlg {
  background: linear-gradient(168deg, #1a2436 0%, #0d1320 58%, #070b12 100%) !important;
  border: 1rpx solid rgba(255, 255, 255, 0.10) !important;
  box-shadow: 0 32rpx 90rpx rgba(0, 0, 0, 0.62), inset 0 1rpx 0 rgba(255, 255, 255, 0.07) !important;
}
.theme-obsidian .theme-dlg .ad-badge {
  background: rgba(79, 140, 255, 0.16) !important;
  border-color: rgba(79, 140, 255, 0.45) !important;
}
.theme-obsidian .theme-dlg .ad-ico {
  color: #7eb1ff !important;
  text-shadow: none !important;
}
.theme-obsidian .color-item.active,
.theme-obsidian .font-item.active {
  border-color: rgba(79, 140, 255, 0.82);
  background: rgba(79, 140, 255, 0.11);
  box-shadow: 0 8rpx 20rpx rgba(0, 0, 0, 0.25);
}
.theme-obsidian .font-item.active .font-item-name { color: #8ab8ff; }
.theme-obsidian .color-check,
.theme-obsidian .font-item-check {
  background: #4f8cff;
  box-shadow: 0 2rpx 8rpx rgba(79, 140, 255, 0.4);
}
.theme-obsidian .color-check-t,
.theme-obsidian .font-item-check { color: #ffffff; }
.theme-obsidian .seg-btn.active {
  background: rgba(79, 140, 255, 0.14);
  border-color: rgba(79, 140, 255, 0.80);
  box-shadow: inset 0 0 0 1rpx rgba(79, 140, 255, 0.32);
}
.theme-obsidian .theme-done {
  background: linear-gradient(135deg, #5b9bff 0%, #2f6fe6 100%);
  box-shadow: 0 10rpx 26rpx rgba(47, 111, 230, 0.35);
}
.theme-obsidian .theme-done-t { color: #ffffff; }

/* ---------- 2. 灰 · 工业金属 ---------- */
.theme-graphite .app::before,
.theme-graphite .app::after { display: none; }
.theme-graphite .brand-name {
  color: #e6edf5;
  font-weight: 700;
  letter-spacing: 2rpx;
}
.theme-graphite .palette-btn {
  border-radius: 4rpx;
  background: #2a3038;
  border: 1rpx solid rgba(255, 255, 255, 0.18);
  box-shadow: inset 0 1rpx 0 rgba(255, 255, 255, 0.10), 0 3rpx 0 rgba(0, 0, 0, 0.42);
}
.theme-graphite .palette-btn:active {
  transform: translateY(3rpx);
  box-shadow: inset 0 2rpx 4rpx rgba(0, 0, 0, 0.4);
}
.theme-graphite .hero {
  border: 1rpx solid rgba(255, 255, 255, 0.15);
  border-radius: 8rpx;
  box-shadow: inset 0 1rpx 0 rgba(255, 255, 255, 0.08), 0 10rpx 24rpx rgba(0, 0, 0, 0.36);
}
.theme-graphite .ac-foot-row {
  flex-direction: column;
  gap: 8rpx;
}
.theme-graphite .ac-card {
  flex: 1 1 0;
  border-radius: 8rpx;
  padding: 12rpx 16rpx 10rpx;
  background: linear-gradient(160deg, rgba(var(--car-rgb, 184, 196, 212), 0.24) 0%, rgba(255, 255, 255, 0.07) 38%, rgba(255, 255, 255, 0.025) 100%);
  border: 1rpx solid rgba(255, 255, 255, 0.15);
  box-shadow: inset 0 1rpx 0 rgba(255, 255, 255, 0.08), 0 4rpx 0 rgba(0, 0, 0, 0.28);
}
.theme-graphite .ac-head { margin-bottom: 4rpx; }
.theme-graphite .ac-title { letter-spacing: 2rpx; font-weight: 700; }
.theme-graphite .ac-fb { width: 150rpx; border-radius: 4rpx; }
.theme-graphite .ac-t-num { font-size: 48rpx; letter-spacing: 1rpx; }
.theme-graphite .ac-key {
  border-radius: 2rpx;
  transition: transform 0.08s ease, background 0.12s ease, border-color 0.12s ease;
}
.theme-graphite .ac-key:active {
  transform: translateY(3rpx);
  background: rgba(184, 196, 212, 0.18);
}
.theme-graphite .ac-toggle {
  width: 60rpx;
  height: 60rpx;
  border-radius: 4rpx;
  background: #2f3742;
  border: 1rpx solid rgba(255, 255, 255, 0.22);
  box-shadow: inset 0 1rpx 0 rgba(255, 255, 255, 0.12), 0 4rpx 0 rgba(0, 0, 0, 0.36);
}
.theme-graphite .ac-toggle:active {
  transform: translateY(3rpx);
  box-shadow: inset 0 2rpx 4rpx rgba(0, 0, 0, 0.45);
}
.theme-graphite .act-ring { border-radius: 3rpx; }
.theme-graphite .ac-more {
  border-top-color: rgba(255, 255, 255, 0.10);
  padding-top: 6rpx;
  padding-bottom: 0;
}
.theme-graphite .ac-more-t { letter-spacing: 1.5rpx; font-weight: 600; }
.theme-graphite .foot {
  flex: 0 0 auto;
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 6rpx;
}
.theme-graphite .foot-row {
  flex-direction: column;
  justify-content: center;
  gap: 4rpx;
  padding: 10rpx 2rpx;
  border-radius: 4rpx;
  background: linear-gradient(180deg, rgba(var(--car-rgb, 184, 196, 212), 0.14) 0%, transparent 55%), #232a33;
  border: 1rpx solid rgba(255, 255, 255, 0.13);
  box-shadow: inset 0 1rpx 0 rgba(255, 255, 255, 0.08), 0 3rpx 0 rgba(0, 0, 0, 0.3);
}
.theme-graphite .foot-row:active {
  transform: translateY(3rpx);
  background: #323b47;
  box-shadow: inset 0 2rpx 4rpx rgba(0, 0, 0, 0.35);
}
.theme-graphite .fi-dot {
  width: 6rpx;
  height: 6rpx;
  margin-right: 0;
  border-radius: 1rpx;
  box-shadow: none;
}
.theme-graphite .fi-dot::after { content: none; }
.theme-graphite .fi-t { flex: 0 0 auto; font-size: 18rpx; letter-spacing: 1rpx; }
.theme-graphite .fi-val { margin-right: 0; font-size: 18rpx; }
.theme-graphite .fi-arrow { display: none; }
.theme-graphite .ctrl-layout-btn {
  border-radius: 4rpx;
  background: #2a3038;
  border-color: rgba(255, 255, 255, 0.16);
  box-shadow: 0 3rpx 0 rgba(0, 0, 0, 0.35);
}
.theme-graphite .ctrl-layout-t { letter-spacing: 1.5rpx; }
.theme-graphite .gcard.g-lock { --ctrl-c: 184, 196, 212; }
.theme-graphite .gcard.g-unlock { --ctrl-c: 91, 227, 139; }
.theme-graphite .gcard.g-engine { --ctrl-c: 255, 196, 92; }
.theme-graphite .gcard.g-trunk { --ctrl-c: 255, 123, 123; }
.theme-graphite .grid .gcard {
  position: relative;
  border-radius: 4rpx;
  clip-path: polygon(0 0, calc(100% - 14rpx) 0, 100% 14rpx, 100% 100%, 0 100%);
  border: 1rpx solid rgba(255, 255, 255, 0.16);
  gap: 14rpx;
  transition: transform 0.08s ease, box-shadow 0.1s ease, background 0.12s ease;
}
.theme-graphite .grid .gcard:not(.inflight):not(.cooling):not(.hit) {
  background: linear-gradient(180deg, rgba(var(--car-rgb, 184, 196, 212), 0.22) 0%, rgba(var(--car-rgb, 184, 196, 212), 0) 48%), linear-gradient(135deg, rgba(var(--ctrl-c), 0.20) 0%, rgba(255, 255, 255, 0.04) 48%, rgba(0, 0, 0, 0.16) 100%);
  box-shadow: inset 0 1rpx 0 rgba(255, 255, 255, 0.12), 0 4rpx 0 rgba(0, 0, 0, 0.35);
}
.theme-graphite .grid .gicon {
  filter: brightness(0) invert(0.84);
  opacity: 0.95;
}
.theme-graphite .grid .glabel {
  font-weight: 700;
  letter-spacing: 1.5rpx;
  color: #eef3f8;
  text-shadow: none;
}
.theme-graphite .grid.ctrl-cols-2 .gcard {
  flex-direction: row;
  justify-content: flex-start;
  padding: 0 18rpx 0 20rpx;
  border-left: 6rpx solid rgba(var(--ctrl-c), 0.92);
}
.theme-graphite .grid.ctrl-cols-2.ctrl-icon-only .gcard {
  justify-content: center;
  padding: 0;
}
.theme-graphite .grid.ctrl-cols-4 .gcard {
  flex-direction: column;
  justify-content: center;
  padding: 6rpx 4rpx;
  gap: 4rpx;
  border-left: 1rpx solid rgba(255, 255, 255, 0.16);
  border-bottom: 4rpx solid rgba(var(--ctrl-c), 0.92);
}
.theme-graphite .grid .gcard:active {
  transform: translateY(4rpx);
  box-shadow: inset 0 4rpx 8rpx rgba(0, 0, 0, 0.45);
}
.theme-graphite .grid .gcard.hit {
  border-color: #ffffff;
  transform: scale(0.97) translateY(2rpx);
}

/* ---------- 3. 橙 · 熔岩机甲 ---------- */
.theme-ember .app::before { background: radial-gradient(circle at 45% 40%, rgba(255, 90, 30, 0.34), rgba(255, 90, 30, 0) 70%); }
.theme-ember .app::after { background: radial-gradient(circle at 50% 50%, rgba(255, 170, 60, 0.20), rgba(255, 170, 60, 0) 70%); }
.theme-ember .brand-name {
  color: #ffd8b4;
  font-style: italic;
  font-weight: 800;
  letter-spacing: 1rpx;
  text-shadow: 0 0 18rpx rgba(255, 120, 40, 0.55);
}
.theme-ember .palette-btn {
  border-radius: 8rpx;
  background: linear-gradient(135deg, #3a1809, #1e0b04);
  border: 2rpx solid rgba(255, 138, 61, 0.42);
  box-shadow: 0 4rpx 0 rgba(90, 24, 2, 0.55);
}
.theme-ember .palette-btn:active { transform: translateY(3rpx) scale(0.97); }
.theme-ember .hero {
  border-radius: 16rpx;
  border: 2rpx solid rgba(255, 138, 61, 0.24);
  box-shadow: inset 0 0 44rpx rgba(255, 90, 30, 0.14), 0 16rpx 36rpx rgba(0, 0, 0, 0.45);
}
.theme-ember .ac-card {
  border-radius: 12rpx;
  background: linear-gradient(160deg, rgba(var(--car-rgb, 255, 138, 61), 0.34) 0%, rgba(66, 28, 10, 0.90) 38%, rgba(24, 10, 4, 0.95) 100%);
  border: 2rpx solid rgba(255, 138, 61, 0.30);
  box-shadow: 0 10rpx 0 rgba(70, 22, 2, 0.35), inset 0 1rpx 0 rgba(255, 200, 150, 0.18);
}
.theme-ember .ac-key {
  border-radius: 6rpx;
  background: rgba(255, 138, 61, 0.10);
  border: 2rpx solid rgba(255, 138, 61, 0.26);
  box-shadow: 0 4rpx 0 rgba(80, 25, 2, 0.40);
  transition: transform 0.1s ease, box-shadow 0.15s ease, background 0.15s ease;
}
.theme-ember .ac-key:active {
  transform: translateY(3rpx) scale(0.96);
  background: rgba(255, 138, 61, 0.28);
  box-shadow: 0 0 22rpx rgba(255, 110, 40, 0.62);
}
.theme-ember .ac-key.on {
  background: linear-gradient(135deg, #ffa14f, #ff5a2a);
  border-color: rgba(255, 205, 150, 0.7);
  box-shadow: 0 0 22rpx rgba(255, 100, 30, 0.62), inset 0 1rpx 0 rgba(255, 235, 210, 0.35);
}
.theme-ember .ac-key-t { font-style: italic; }
.theme-ember .ac-toggle {
  border-radius: 10rpx;
  background: linear-gradient(135deg, #3a1809, #220d05);
  border: 2rpx solid rgba(255, 138, 61, 0.46);
  box-shadow: 0 5rpx 0 rgba(90, 28, 2, 0.52);
}
.theme-ember .ac-toggle:active { transform: translateY(4rpx) scale(0.96); }
.theme-ember .act-ring { border-radius: 8rpx; }
.theme-ember .act-bar { border-radius: 1rpx; }
.theme-ember .ac-more {
  box-shadow: 0 3rpx 0 rgba(80, 25, 2, 0.35);
  border: 2rpx solid rgba(255, 138, 61, 0.24);
}
.theme-ember .ac-more-t { font-style: italic; font-weight: 700; }
.theme-ember .foot-row {
  border-radius: 8rpx;
  background: linear-gradient(180deg, rgba(var(--car-rgb, 255, 138, 61), 0.18) 0%, transparent 55%), linear-gradient(135deg, rgba(255, 138, 61, 0.16), rgba(30, 12, 5, 0.78));
  border: 2rpx solid rgba(255, 138, 61, 0.22);
  clip-path: polygon(0 0, 100% 0, 100% calc(100% - 12rpx), calc(100% - 12rpx) 100%, 0 100%);
  box-shadow: none;
}
.theme-ember .foot-row:active {
  transform: scale(0.97) rotate(-0.6deg);
  background: rgba(255, 138, 61, 0.3);
}
.theme-ember .ctrl-layout-btn {
  border-radius: 4rpx;
  background: rgba(255, 138, 61, 0.14);
  border: 2rpx solid rgba(255, 138, 61, 0.32);
  clip-path: polygon(0 0, 100% 0, 100% calc(100% - 8rpx), calc(100% - 8rpx) 100%, 0 100%);
}
.theme-ember .ctrl-layout-t { color: #ffc08a; font-style: italic; font-weight: 700; }
.theme-ember .gcard.g-lock { --ctrl-c: 255, 160, 80; }
.theme-ember .gcard.g-unlock { --ctrl-c: 87, 227, 137; }
.theme-ember .gcard.g-engine { --ctrl-c: 255, 194, 74; }
.theme-ember .gcard.g-trunk { --ctrl-c: 255, 90, 42; }
.theme-ember .grid .gcard {
  position: relative;
  flex-direction: column-reverse;
  justify-content: center;
  gap: 6rpx;
  border-radius: 4rpx;
  clip-path: polygon(0 0, 100% 0, 100% calc(100% - 22rpx), calc(100% - 22rpx) 100%, 0 100%);
  border: 2rpx solid rgba(var(--ctrl-c), 0.52);
  transition: transform 0.12s ease, box-shadow 0.16s ease;
}
.theme-ember .grid .gcard:not(.inflight):not(.cooling):not(.hit) {
  background: linear-gradient(180deg, rgba(var(--car-rgb, 255, 138, 61), 0.28) 0%, rgba(var(--car-rgb, 255, 138, 61), 0) 46%), linear-gradient(145deg, rgba(var(--ctrl-c), 0.30) 0%, rgba(48, 17, 5, 0.88) 56%, rgba(18, 7, 2, 0.96) 100%);
  box-shadow: inset 0 0 26rpx rgba(var(--ctrl-c), 0.14), inset 0 1rpx 0 rgba(255, 220, 180, 0.16);
}
.theme-ember .grid .gicon {
  filter: brightness(0) invert(1) drop-shadow(0 0 10rpx rgba(var(--ctrl-c), 0.85));
}
.theme-ember .grid .glabel {
  font-weight: 800;
  font-style: italic;
  letter-spacing: 2rpx;
  color: #fff1e4;
  text-shadow: 0 0 10rpx rgba(var(--ctrl-c), 0.55);
}
.theme-ember .grid .gcard:active {
  transform: scale(0.95) rotate(-1deg);
  box-shadow: 0 0 0 2rpx rgba(var(--ctrl-c), 0.65), 0 0 30rpx rgba(var(--ctrl-c), 0.55);
}
.theme-ember .grid .gcard.hit {
  border-color: rgba(255, 255, 255, 0.88);
  animation: emberHit 0.36s ease;
  box-shadow: 0 0 38rpx rgba(var(--ctrl-c), 0.9), inset 0 0 0 2rpx rgba(255, 255, 255, 0.5);
}
.theme-ember .grid .gcard.hit .glabel {
  color: #ffffff;
  text-shadow: 0 0 12rpx rgba(var(--ctrl-c), 0.9);
}
.theme-ember .grid .gcard.hit .gicon {
  filter: brightness(0) invert(1) drop-shadow(0 0 12rpx rgba(var(--ctrl-c), 0.95));
}

/* ---------- 4. 青 · 哑光暗夜（仿 Ares 极简布局与按键） ---------- */
.theme-aurora .app {
  background: linear-gradient(180deg, #18191b 0%, #131415 46%, #0d0e0f 100%);
}
.theme-aurora .app::before,
.theme-aurora .app::after { display: none; }
.theme-aurora .brand-name {
  color: #f3f4f5;
  font-size: 38rpx;
  font-weight: 700;
  letter-spacing: 0.4rpx;
  text-shadow: none;
}
.theme-aurora .palette-btn {
  width: 60rpx;
  height: 60rpx;
  background: #242628;
  border: none;
  box-shadow: none;
  backdrop-filter: none;
}
.theme-aurora .palette-ico {
  filter: grayscale(1) brightness(1.9);
  opacity: 0.82;
}

/* 顶部状态：低对比哑光胶囊 */
.theme-aurora .hs-engine {
  background: transparent;
  border-color: transparent;
  backdrop-filter: none;
  color: rgba(180, 185, 190, 0.76);
  font-weight: 500;
  padding-left: 2rpx;
}
.theme-aurora .hs-engine.running,
.theme-aurora .hs-engine.starting,
.theme-aurora .hs-engine.failed {
  background: rgba(24, 25, 27, 0.72);
  border-color: rgba(255, 255, 255, 0.06);
  color: #f3f4f5;
  font-weight: 600;
  padding-left: 10rpx;
}
.theme-aurora .hs-pill {
  background: rgba(24, 25, 27, 0.72);
  border-color: rgba(255, 255, 255, 0.06);
  color: rgba(224, 228, 232, 0.86);
}
.theme-aurora .hs-lock.locked { color: #f3f4f5; }
.theme-aurora .hs-lock.locked .hs-dot {
  background: #3ddc84;
  box-shadow: 0 0 8rpx rgba(61, 220, 132, 0.5);
}
.theme-aurora .hs-lock.unlocked .hs-pill-text { color: #f2b45a; }
.theme-aurora .sig-bars,
.theme-aurora .sd {
  background: rgba(24, 25, 27, 0.72);
  border-color: rgba(255, 255, 255, 0.06);
  box-shadow: none;
}
.theme-aurora .sig-bar.on {
  background: #8b9299;
  box-shadow: none;
}
.theme-aurora .sd.on {
  color: #dfe3e7;
  border-color: rgba(255, 255, 255, 0.10);
  background: rgba(42, 44, 47, 0.85);
  box-shadow: none;
}
.theme-aurora .hm-cell {
  background: rgba(24, 25, 27, 0.72);
  border-color: rgba(255, 255, 255, 0.05);
  border-radius: 22rpx;
  box-shadow: none;
}

/* 状态栏：左侧纵向一列 */
.theme-aurora .status-card {
  top: 24rpx;
  left: 36rpx;
  right: 36rpx;
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  gap: 8rpx;
}
.theme-aurora .status-line,
.theme-aurora .hero-status {
  display: contents;
}
.theme-aurora .hs-engine { order: 1; }
.theme-aurora .hs-lock { order: 2; }
.theme-aurora .hs-update { order: 4; }
.theme-aurora .status-card > .hs-sub,
.theme-aurora .status-card > .cloud-hint { order: 5; }
.theme-aurora .status-dots {
  position: absolute;
  top: 0;
  right: 0;
  margin-left: 0;
}
.theme-aurora .hero > .hero-meta { display: none; }
.theme-aurora .aurora-hero-meta {
  position: static;
  left: auto;
  right: auto;
  bottom: auto;
  order: 3;
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  justify-content: flex-start;
  gap: 6rpx;
  margin-top: 2rpx;
}
.theme-aurora .aurora-hero-meta .hm-cell {
  flex: 0 0 auto;
  min-width: 0;
  max-width: 340rpx;
  display: inline-flex;
  flex-direction: row;
  align-items: center;
  justify-content: flex-start;
  padding: 6rpx 16rpx;
  background: rgba(24, 25, 27, 0.72);
  border-color: rgba(255, 255, 255, 0.05);
  border-radius: 999rpx;
  box-shadow: none;
  backdrop-filter: blur(20rpx);
}
.theme-aurora .aurora-hero-meta .hm-val {
  font-size: 20rpx;
  line-height: 1.2;
}

/* 主图区：大幅留白，车辆右移，车下柔和落地阴影 */
.theme-aurora .top-title {
  margin-bottom: 4rpx;
}
.theme-aurora .hero {
  order: 1;
  flex: 4.9 1 0;
  min-height: 0;
  justify-content: flex-end;
  margin-bottom: 4rpx;
}
.theme-aurora .hero-car {
  position: relative;
  z-index: 1;
  width: 86%;
  height: 88%;
  margin-left: auto;
  margin-right: 8rpx;
  filter: var(--car-filter) drop-shadow(0 28rpx 40rpx rgba(0, 0, 0, 0.64));
}
.theme-aurora .hero::after {
  content: "";
  position: absolute;
  z-index: 0;
  left: 26%;
  right: 6%;
  bottom: 12%;
  height: 18%;
  background: radial-gradient(ellipse at 50% 50%, rgba(0, 0, 0, 0.62) 0%, rgba(0, 0, 0, 0.22) 48%, rgba(0, 0, 0, 0) 76%);
  filter: blur(10rpx);
  pointer-events: none;
}

/* 车辆控制改为参考图的四枚无框扁平图标行 */
.theme-aurora .ac-foot-row { display: contents; }
.theme-aurora .ctrl-bar {
  order: 3;
  height: 24rpx;
  margin-bottom: 4rpx;
  justify-content: flex-end;
}
.theme-aurora .ctrl-layout-btn {
  height: 24rpx;
  padding: 0 4rpx;
  background: transparent;
  border: none;
  box-shadow: none;
}
.theme-aurora .ctrl-layout-ico,
.theme-aurora .ctrl-layout-t { color: rgba(148, 154, 160, 0.72); }
.theme-aurora .grid,
.theme-aurora .grid.ctrl-cols-2,
.theme-aurora .grid.ctrl-cols-4,
.theme-aurora .grid.ctrl-cols-2.ctrl-size-sm,
.theme-aurora .grid.ctrl-cols-2.ctrl-size-std,
.theme-aurora .grid.ctrl-cols-2.ctrl-size-lg,
.theme-aurora .grid.ctrl-cols-4.ctrl-size-sm,
.theme-aurora .grid.ctrl-cols-4.ctrl-size-std,
.theme-aurora .grid.ctrl-cols-4.ctrl-size-lg {
  order: 2;
  flex: 0 0 98rpx;
  height: 98rpx;
  grid-template-columns: repeat(4, 1fr);
  grid-template-rows: 1fr;
  gap: 8rpx;
  margin-bottom: 4rpx;
  --gicon: 48rpx;
  --glabel: 20rpx;
  --ggap: 0rpx;
  --gpad: 0rpx;
}
.theme-aurora .grid .gcard,
.theme-aurora .grid.ctrl-cols-4 .gcard {
  position: relative;
  overflow: visible;
  padding: 0;
  border-radius: 24rpx;
  border: none;
  background: transparent;
  box-shadow: none;
  backdrop-filter: none;
  transition: transform 0.14s ease, background 0.16s ease;
}
.theme-aurora .grid .gcard::before,
.theme-aurora .grid .gcard::after {
  content: none;
  display: none;
}
.theme-aurora .grid .gicon,
.theme-aurora .grid.ctrl-icon-only .gicon {
  width: 48rpx;
  height: 48rpx;
  opacity: 0.52;
  filter: brightness(0) invert(1);
  transition: opacity 0.16s ease, transform 0.16s ease, filter 0.16s ease;
}
.theme-aurora .grid .glabel { display: none; }
.theme-aurora .grid .gcard:active {
  transform: scale(0.92);
  background: rgba(255, 255, 255, 0.06);
  box-shadow: none;
}
.theme-aurora .grid .gcard:active .gicon { opacity: 0.95; }
.theme-aurora .grid .gcard.inflight,
.theme-aurora .grid .gcard.cooling {
  background: rgba(255, 255, 255, 0.05);
  border: none;
  box-shadow: none;
}
.theme-aurora .grid .gcard.inflight .gicon,
.theme-aurora .grid .gcard.cooling .gicon {
  opacity: 1;
  transform: scale(1.05);
  filter: brightness(0) invert(1) drop-shadow(0 0 10rpx rgba(62, 232, 203, 0.6));
}
.theme-aurora .grid .gcard.hit {
  background: rgba(62, 232, 203, 0.10);
  border: none;
  animation: none;
  transform: scale(0.94);
  box-shadow: none;
}
.theme-aurora .grid .gcard.hit .gicon {
  opacity: 1;
  transform: scale(1.12);
  filter: brightness(0) invert(1) drop-shadow(0 0 12rpx rgba(62, 232, 203, 0.8));
}
.theme-aurora .grid .gcard.inflight .glabel,
.theme-aurora .grid .gcard.cooling .glabel,
.theme-aurora .grid .gcard.hit .glabel { display: none; }

/* 空调卡：参考图式哑光大圆角卡 + 克制的青色点缀 */
.theme-aurora .ac-card {
  order: 3;
  flex: 2.15 1 0;
  min-height: 0;
  margin-bottom: 8rpx;
  border: none;
  border-radius: 30rpx;
  background: #1c1e20;
  box-shadow: inset 0 1rpx 0 rgba(255, 255, 255, 0.035);
  backdrop-filter: none;
  padding: 14rpx 16rpx 12rpx;
}
.theme-aurora .ac-card.on { border: none; }
.theme-aurora .ac-head { margin-bottom: 4rpx; }
.theme-aurora .ac-title {
  font-size: 24rpx;
  font-weight: 700;
  color: #f3f4f5;
  letter-spacing: 0.2rpx;
}
.theme-aurora .ac-snow {
  width: 34rpx;
  height: 34rpx;
  background: #26282b;
  border: none;
  box-shadow: none;
}
.theme-aurora .ac-snow.on {
  background: rgba(62, 232, 203, 0.16);
  border: none;
  box-shadow: none;
}
.theme-aurora .ac-snow-i { opacity: 0.75; }
.theme-aurora .ac-snow.on .ac-snow-i {
  opacity: 1;
  filter: brightness(0) invert(1) drop-shadow(0 0 5rpx rgba(62, 232, 203, 0.55));
}
.theme-aurora .ac-badge {
  font-size: 20rpx;
  padding: 0;
  border: none;
  background: transparent;
  color: rgba(164, 170, 176, 0.75);
}
.theme-aurora .ac-badge.on {
  color: #63ead6;
  background: transparent;
  border: none;
}
.theme-aurora .ac-toggle {
  width: 54rpx;
  height: 54rpx;
  border-radius: 50%;
  background: #27292c;
  border: none;
  box-shadow: none;
  transition: background 0.2s ease, transform 0.12s ease;
}
.theme-aurora .ac-toggle:active { transform: scale(0.9); box-shadow: none; }
.theme-aurora .ac-toggle.on {
  background: #3ee8cb;
  border: none;
  box-shadow: none;
}
.theme-aurora .ac-toggle .act-ring { border-color: rgba(170, 176, 182, 0.72); }
.theme-aurora .ac-toggle .act-bar { background: rgba(170, 176, 182, 0.72); }
.theme-aurora .ac-toggle.on .act-ring { border-color: #07110f; border-top-color: transparent; }
.theme-aurora .ac-toggle.on .act-bar { background: #07110f; }
.theme-aurora .ac-fb {
  width: 40%;
  padding: 8rpx 6rpx;
  border-radius: 22rpx;
  background: #252729;
  border: none;
  box-shadow: none;
}
.theme-aurora .ac-t-num {
  font-size: 64rpx;
  font-weight: 700;
  color: #f4f5f6;
  text-shadow: none;
  letter-spacing: -1rpx;
}
.theme-aurora .ac-fb-lv { font-size: 24rpx; font-weight: 600; color: #c8ccd0; }
.theme-aurora .ac-fb-lv.auto { font-size: 18rpx; color: #63ead6; letter-spacing: 1rpx; }
.theme-aurora .ac-fb-ac {
  font-size: 14rpx;
  color: #63ead6;
  background: rgba(62, 232, 203, 0.14);
  border: none;
}
.theme-aurora .ac-key {
  min-height: 44rpx;
  border-radius: 18rpx;
  background: #282a2d;
  border: none;
  box-shadow: none;
  transition: background 0.15s ease, transform 0.1s ease;
}
.theme-aurora .ac-key:active {
  transform: scale(0.95);
  background: #34373b;
  box-shadow: none;
}
.theme-aurora .ac-key.on {
  background: rgba(62, 232, 203, 0.16);
  border: none;
  box-shadow: none;
}
.theme-aurora .ac-key-s { font-size: 32rpx; color: #eef0f2; }
.theme-aurora .ac-key-t { font-size: 19rpx; color: #d6d9dc; letter-spacing: 0.4rpx; }
.theme-aurora .ac-key.on .ac-key-s,
.theme-aurora .ac-key.on .ac-key-t { color: #7df1df; }
.theme-aurora .ac-key.acc {
  background: rgba(62, 232, 203, 0.22);
  border: none;
  box-shadow: none;
}
.theme-aurora .ac-more {
  justify-content: center;
  gap: 10rpx;
  height: 60rpx;
  margin-top: 6rpx;
  padding: 0 22rpx;
  border-top: none;
  border-radius: 20rpx;
  background: #27292c;
  border: none;
  box-shadow: none;
}
.theme-aurora .ac-more:active { transform: scale(0.985); opacity: 1; background: #303336; }
.theme-aurora .ac-more-t {
  font-size: 23rpx;
  font-weight: 600;
  color: #e9ebee;
  letter-spacing: 0.4rpx;
}
.theme-aurora .ac-more-arrow {
  display: inline;
  font-size: 26rpx;
  color: #878d93;
}

/* 底部快捷入口：参考图式整条圆角操作栏 */
.theme-aurora .foot {
  order: 4;
  flex: 0 0 72rpx;
  height: 72rpx;
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 4rpx;
  padding: 6rpx;
  box-sizing: border-box;
  border-radius: 24rpx;
  background: #1d1f21;
  box-shadow: inset 0 1rpx 0 rgba(255, 255, 255, 0.035);
}
.theme-aurora .foot-row {
  flex-direction: row;
  justify-content: center;
  gap: 4rpx;
  padding: 0 4rpx;
  border-radius: 20rpx;
  background: transparent;
  border: none;
  box-shadow: none;
}
.theme-aurora .foot-row:active {
  transform: scale(0.96);
  background: rgba(255, 255, 255, 0.06);
}
.theme-aurora .fi-dot,
.theme-aurora .fi-dot::after { display: none; content: none; }
.theme-aurora .fi-arrow { display: none; }
.theme-aurora .fi-t {
  flex: 0 0 auto;
  font-size: 19rpx;
  font-weight: 500;
  color: #d5d8db;
}
.theme-aurora .fi-val { margin-right: 0; font-size: 19rpx; color: #8f959b; }
.theme-aurora .fi-val.on { color: #63ead6; text-shadow: none; }

/* 空调详情弹窗：延续扁平哑光按键 */
.theme-aurora .ac-dlg {
  background: #1c1e20;
  border: none;
  box-shadow: 0 -10rpx 40rpx rgba(0, 0, 0, 0.45);
}
.theme-aurora .ad-key {
  border-radius: 20rpx;
  background: #282a2d;
  border: none;
  box-shadow: none;
}
.theme-aurora .ad-key.on {
  background: rgba(62, 232, 203, 0.16);
  border: none;
  box-shadow: none;
}
.theme-aurora .ad-key.on .ad-key-t,
.theme-aurora .ad-key.on .ad-key-s { color: #7df1df; }
.theme-aurora .ad-fb {
  background: #252729;
  border: none;
  box-shadow: none;
}

/* 弹窗选中态统一为青主题色 */
.theme-aurora .theme-dlg {
  background: linear-gradient(168deg, #222426 0%, #151618 60%, #0d0e0f 100%) !important;
  border: 1rpx solid rgba(255, 255, 255, 0.07) !important;
}
.theme-aurora .theme-dlg .ad-badge {
  background: rgba(62, 232, 203, 0.14) !important;
  border-color: rgba(62, 232, 203, 0.42) !important;
}
.theme-aurora .theme-dlg .ad-ico { color: #63ead6 !important; }
.theme-aurora .color-item.active,
.theme-aurora .font-item.active {
  border-color: rgba(62, 232, 203, 0.78);
  background: rgba(62, 232, 203, 0.10);
}
.theme-aurora .font-item.active .font-item-name { color: #63ead6; }
.theme-aurora .color-check,
.theme-aurora .font-item-check {
  background: #3ee8cb;
  box-shadow: none;
}
.theme-aurora .color-check-t,
.theme-aurora .font-item-check { color: #07110f; }
.theme-aurora .seg-btn.active {
  background: rgba(62, 232, 203, 0.12);
  border-color: rgba(62, 232, 203, 0.78);
  box-shadow: inset 0 0 0 1rpx rgba(62, 232, 203, 0.28);
}
.theme-aurora .theme-done {
  background: #3ee8cb;
  box-shadow: none;
}
.theme-aurora .theme-done-t { color: #07110f; }

/* ---------- 5. 紫 · 糖果贴纸（亮色） ---------- */
.theme-violet .app::before { background: radial-gradient(circle at 40% 40%, rgba(255, 95, 162, 0.30), rgba(255, 95, 162, 0) 70%); }
.theme-violet .app::after { background: radial-gradient(circle at 50% 50%, rgba(124, 58, 237, 0.20), rgba(124, 58, 237, 0) 70%); }
.theme-violet .brand-name {
  color: #35195f;
  font-weight: 800;
  letter-spacing: 1rpx;
}
.theme-violet .palette-btn {
  border: 4rpx solid #ffffff;
  box-shadow: 0 6rpx 0 rgba(124, 58, 237, 0.24), 0 10rpx 18rpx rgba(124, 58, 237, 0.16);
  background: #f7efff;
}
.theme-violet .palette-btn:active {
  transform: translateY(4rpx) scale(0.96);
  box-shadow: 0 2rpx 0 rgba(124, 58, 237, 0.24);
}
.theme-violet .hero {
  border: 4rpx solid #ffffff;
  border-radius: 44rpx;
  box-shadow: 0 10rpx 0 rgba(124, 58, 237, 0.18), 0 20rpx 36rpx rgba(124, 58, 237, 0.16);
}
.theme-violet .ac-card {
  border-radius: 40rpx;
  border: 4rpx solid #ffffff;
  background: linear-gradient(160deg, rgba(var(--car-rgb, 180, 120, 250), 0.20) 0%, #ffffff 34%, #f8f0ff 100%);
  box-shadow: 0 10rpx 0 rgba(124, 58, 237, 0.18), 0 18rpx 32rpx rgba(124, 58, 237, 0.14);
}
.theme-violet .ac-key {
  border-radius: 20rpx;
  background: #f2e8ff;
  border: 3rpx solid #ffffff;
  box-shadow: 0 4rpx 0 rgba(124, 58, 237, 0.20);
  transition: transform 0.12s ease, box-shadow 0.14s ease, background 0.14s ease;
}
.theme-violet .ac-key:active {
  transform: translateY(3rpx) scale(0.95);
  background: #e6d4ff;
  box-shadow: 0 1rpx 0 rgba(124, 58, 237, 0.20);
}
.theme-violet .ac-key.on {
  background: linear-gradient(135deg, #7c3aed, #ff5fa2);
  border-color: #ffffff;
  box-shadow: 0 4rpx 0 rgba(124, 58, 237, 0.30);
}
.theme-violet .ac-toggle {
  border-radius: 26rpx;
  border: 4rpx solid #ffffff;
  background: linear-gradient(160deg, #efe3ff, #dcc4ff);
  box-shadow: 0 6rpx 0 rgba(124, 58, 237, 0.22);
}
.theme-violet .ac-toggle:active {
  transform: translateY(3rpx) scale(0.95);
  box-shadow: 0 2rpx 0 rgba(124, 58, 237, 0.22);
}
.theme-violet .act-ring { border-radius: 50%; }
.theme-violet .ac-more {
  border-top: none;
  border-radius: 999rpx;
  background: #f2e8ff;
  justify-content: center;
  padding: 8rpx 12rpx 2rpx;
}
.theme-violet .ac-more-arrow { display: none; }
.theme-violet .foot-row {
  border-radius: 22rpx;
  border: 3rpx solid #ffffff;
  background: linear-gradient(180deg, rgba(var(--car-rgb, 180, 120, 250), 0.10) 0%, transparent 55%), #ffffff;
  box-shadow: 0 5rpx 0 rgba(124, 58, 237, 0.18);
}
.theme-violet .foot-row:active {
  transform: translateY(3rpx) scale(0.98);
  box-shadow: 0 2rpx 0 rgba(124, 58, 237, 0.18);
}
.theme-violet .ctrl-layout-btn {
  border: 3rpx solid #ffffff;
  background: #ffffff;
  box-shadow: 0 4rpx 0 rgba(124, 58, 237, 0.20);
}
.theme-violet .ctrl-layout-t { color: #5b21b6; font-weight: 700; }
.theme-violet .gcard.g-lock { --ctrl-c: 124, 58, 237; }
.theme-violet .gcard.g-unlock { --ctrl-c: 22, 163, 74; }
.theme-violet .gcard.g-engine { --ctrl-c: 245, 158, 11; }
.theme-violet .gcard.g-trunk { --ctrl-c: 255, 95, 162; }
.theme-violet .grid .gcard {
  position: relative;
  border: 4rpx solid #ffffff;
  border-radius: 30rpx;
  transition: transform 0.16s cubic-bezier(0.2, 1.3, 0.4, 1), box-shadow 0.16s ease, background 0.16s ease;
}
.theme-violet .grid .gcard:not(.inflight):not(.cooling):not(.hit) {
  background: linear-gradient(180deg, rgba(var(--car-rgb, 180, 120, 250), 0.18) 0%, rgba(var(--car-rgb, 180, 120, 250), 0) 46%), linear-gradient(155deg, #ffffff 0%, rgba(var(--ctrl-c), 0.24) 100%);
  box-shadow: 0 8rpx 0 rgba(var(--ctrl-c), 0.28), 0 14rpx 24rpx rgba(124, 58, 237, 0.14);
}
.theme-violet .grid.ctrl-cols-2 .gcard:nth-child(odd) { transform: rotate(-1.2deg); }
.theme-violet .grid.ctrl-cols-2 .gcard:nth-child(even) { transform: rotate(1.2deg); }
.theme-violet .grid.ctrl-cols-4 .gcard:nth-child(odd) { transform: rotate(-0.5deg); }
.theme-violet .grid.ctrl-cols-4 .gcard:nth-child(even) { transform: rotate(0.5deg); }
.theme-violet .grid .gicon {
  filter: brightness(0);
  opacity: 0.82;
}
.theme-violet .grid .glabel {
  color: #35195f;
  font-weight: 800;
  letter-spacing: 0.4rpx;
  text-shadow: none;
}
.theme-violet .grid .gcard:active {
  transform: translateY(5rpx) rotate(0deg) scale(0.97);
  box-shadow: 0 2rpx 0 rgba(var(--ctrl-c), 0.28), 0 6rpx 12rpx rgba(124, 58, 237, 0.14);
}
.theme-violet .grid .gcard.hit {
  animation: violetPop 0.36s cubic-bezier(0.2, 1.4, 0.4, 1);
  box-shadow: 0 0 0 3rpx #ffffff, 0 0 28rpx rgba(var(--ctrl-c), 0.65);
}
.theme-violet .grid .gcard.hit .glabel {
  color: #35195f;
  text-shadow: none;
}
.theme-violet .grid .gcard.hit .gicon {
  filter: brightness(0) drop-shadow(0 0 8rpx rgba(var(--ctrl-c), 0.75));
}

@keyframes emberHit {
  0% { transform: scale(0.94) rotate(-1.4deg); }
  35% { transform: scale(1.04) rotate(1.2deg); }
  68% { transform: scale(0.98) rotate(-0.6deg); }
  100% { transform: scale(0.93) rotate(0deg); }
}
@keyframes auroraJelly {
  0% { transform: scale(0.90, 0.84); }
  42% { transform: scale(1.05, 0.98); }
  72% { transform: scale(0.98, 0.96); }
  100% { transform: scale(0.94, 0.90); }
}
@keyframes violetPop {
  0% { transform: translateY(2rpx) scale(0.9) rotate(0deg); }
  48% { transform: translateY(-6rpx) scale(1.06) rotate(-1.5deg); }
  78% { transform: translateY(1rpx) scale(0.99) rotate(0.8deg); }
  100% { transform: translateY(0) scale(0.93) rotate(0deg); }
}

/* ================= 车辆图片区：满幅无边框 + 向下方区域颜色过渡 ================= */
.app {
  background:
    linear-gradient(180deg,
      rgba(var(--car-rgb, 120, 150, 220), 0) 0%,
      rgba(var(--car-rgb, 120, 150, 220), 0) 24%,
      rgba(var(--car-rgb, 120, 150, 220), 0.20) 43%,
      rgba(var(--car-rgb, 120, 150, 220), 0.13) 58%,
      rgba(var(--car-rgb, 120, 150, 220), 0.06) 78%,
      rgba(var(--car-rgb, 120, 150, 220), 0.02) 93%,
      rgba(var(--car-rgb, 120, 150, 220), 0) 100%),
    var(--bg-grad);
}
.hero,
.theme-obsidian .hero,
.theme-graphite .hero,
.theme-ember .hero,
.theme-aurora .hero,
.theme-violet .hero,
.theme-snow .hero,
.theme-cyber .hero {
  width: calc(100% + 44rpx);
  margin-left: -22rpx;
  margin-right: -22rpx;
  margin-bottom: 10rpx;
  border: none;
  border-radius: 0;
  box-shadow: none;
  background: transparent;
}
.status-card {
  left: 38rpx;
  right: 38rpx;
}
.hero-meta {
  left: 62rpx;
  right: 62rpx;
}
.hero-car {
  width: 92%;
  height: 88%;
  -webkit-mask-image: radial-gradient(ellipse 70% 62% at 50% 52%, #000000 58%, rgba(0, 0, 0, 0.78) 78%, rgba(0, 0, 0, 0) 100%);
  mask-image: radial-gradient(ellipse 70% 62% at 50% 52%, #000000 58%, rgba(0, 0, 0, 0.78) 78%, rgba(0, 0, 0, 0) 100%);
  -webkit-mask-repeat: no-repeat;
  mask-repeat: no-repeat;
  -webkit-mask-size: 100% 100%;
  mask-size: 100% 100%;
}
.hero-bg {
  -webkit-mask-image: linear-gradient(180deg, #000000 0%, #000000 72%, rgba(0, 0, 0, 0.55) 88%, rgba(0, 0, 0, 0) 100%);
  mask-image: linear-gradient(180deg, #000000 0%, #000000 72%, rgba(0, 0, 0, 0.55) 88%, rgba(0, 0, 0, 0) 100%);
}

/* ================= 橙 · 奶油白 × 荧光黄（仿参考图极简圆角卡片） ================= */
.theme-ember .app {
  background: linear-gradient(180deg, #f8f9fb 0%, #f2f3f6 45%, #e9ebef 100%);
  color: #17181a;
}
.theme-ember .app::before,
.theme-ember .app::after { display: none; }

/* 顶部标题与圆形图标按钮 */
.theme-ember .top-title {
  order: 0;
  margin-bottom: 4rpx;
  padding: 0 8rpx;
}
.theme-ember .brand-name {
  color: #17181a;
  font-size: 42rpx;
  font-weight: 800;
  font-style: normal;
  letter-spacing: -0.6rpx;
  text-shadow: none;
}
.theme-ember .palette-btn {
  width: 64rpx;
  height: 64rpx;
  border-radius: 50%;
  background: #ffffff;
  border: none;
  box-shadow: 0 8rpx 22rpx rgba(24, 27, 34, 0.10);
  backdrop-filter: none;
}
.theme-ember .palette-btn:active { transform: scale(0.92); }
.theme-ember .palette-ico {
  filter: grayscale(1) contrast(1.15);
  font-size: 28rpx;
}

/* 车辆图片区上方状态胶囊 */
.theme-ember .status-card {
  top: 14rpx;
  left: 28rpx;
  right: 28rpx;
  gap: 6rpx;
}
.theme-ember .hs-engine,
.theme-ember .hs-pill {
  height: 42rpx;
  padding: 0 14rpx;
  border-radius: 999rpx;
  background: rgba(255, 255, 255, 0.88);
  border: 1rpx solid rgba(255, 255, 255, 0.92);
  color: #17181a;
  font-weight: 600;
  box-shadow: 0 6rpx 16rpx rgba(24, 27, 34, 0.08);
  backdrop-filter: blur(18rpx);
}
.theme-ember .hs-engine { color: #4b5058; }
.theme-ember .hs-engine.running,
.theme-ember .hs-engine.starting,
.theme-ember .hs-engine.failed {
  background: #ffffff;
  border-color: #ffffff;
  color: #17181a;
}
.theme-ember .hs-lock.unlocked .hs-pill-text { color: #b45309; }
.theme-ember .hs-lock.unknown .hs-pill-text { color: #7a8088; }
.theme-ember .hs-update { color: #6a7078; font-weight: 500; }
.theme-ember .status-dots { gap: 6rpx; }
.theme-ember .sig-bars,
.theme-ember .sd {
  height: 42rpx;
  background: rgba(255, 255, 255, 0.88);
  border: 1rpx solid rgba(255, 255, 255, 0.92);
  box-shadow: 0 6rpx 16rpx rgba(24, 27, 34, 0.08);
  backdrop-filter: blur(18rpx);
  color: #6a7078;
  border-radius: 999rpx;
}
.theme-ember .sig-bar { background: #d8dce2; }
.theme-ember .sig-bar.on {
  background: #17181a;
  box-shadow: none;
}
.theme-ember .sd { padding: 0 12rpx; }
.theme-ember .sd.on {
  background: #e9ff00;
  border-color: transparent;
  color: #15170f;
  box-shadow: 0 6rpx 16rpx rgba(206, 226, 0, 0.24);
}
.theme-ember .cloud-hint {
  background: rgba(255, 255, 255, 0.9);
  color: #4b5058;
  border-radius: 999rpx;
  box-shadow: 0 8rpx 20rpx rgba(24, 27, 34, 0.08);
}
.theme-ember .cloud-hint.unbound-inline {
  background: #e9ff00;
  color: #15170f;
  font-weight: 700;
  padding: 6rpx 18rpx;
}
.theme-ember .hs-sub { color: #6a7078; }
.theme-ember .hs-sub.warn { color: #dc2626; }

/* 车辆图片：居中深色车图，下方三枚白色圆角数据卡 */
.theme-ember .hero {
  order: 1;
  flex: 4.3 1 0;
  min-height: 0;
  align-items: center;
  justify-content: center;
  margin-bottom: 8rpx;
  background: transparent;
}
.theme-ember .hero-car {
  position: relative;
  z-index: 1;
  width: 90%;
  height: 80%;
  margin-top: -52rpx;
  filter: var(--car-filter) drop-shadow(0 26rpx 38rpx rgba(24, 27, 34, 0.24));
  -webkit-mask-image: none;
  mask-image: none;
}
.theme-ember .hero-meta {
  left: 0;
  right: 0;
  bottom: 4rpx;
  display: grid;
  grid-template-columns: repeat(3, 196rpx);
  gap: 10rpx;
  justify-content: center;
}
.theme-ember .hm-cell {
  flex: none;
  min-height: 54rpx;
  padding: 9rpx 6rpx;
  background: #ffffff;
  border: none;
  border-radius: 22rpx;
  box-shadow: 0 8rpx 18rpx rgba(24, 27, 34, 0.08);
  backdrop-filter: none;
}
.theme-ember .hm-val {
  color: #17181a;
  font-size: 22rpx;
  font-weight: 700;
  text-shadow: none;
}
.theme-ember .hm-val.door-alert {
  font-size: 17rpx;
  padding: 0 2rpx;
}
.theme-ember .hm-val.green { color: #17181a; }
.theme-ember .hm-val.orange { color: #b45309; }
.theme-ember .hm-val.dim { color: #a0a5ad; }
.theme-ember .hm-cell.warn .hm-val { color: #dc2626; }

/* 布局按钮 */
.theme-ember .ctrl-bar {
  order: 2;
  height: 28rpx;
  margin-bottom: 6rpx;
  padding: 0 8rpx;
  justify-content: flex-end;
}
.theme-ember .ctrl-layout-btn {
  height: 28rpx;
  padding: 0 14rpx;
  border-radius: 999rpx;
  background: rgba(255, 255, 255, 0.72);
  border: none;
  box-shadow: none;
  clip-path: none;
}
.theme-ember .ctrl-layout-ico,
.theme-ember .ctrl-layout-t {
  color: #7a8088;
  font-style: normal;
  font-weight: 500;
}

/* 车辆控制：参考图式白色胶囊底栏 + 圆形图标按钮，按下/执行切换荧光黄圆钮 */
.theme-ember .grid,
.theme-ember .grid.ctrl-cols-2,
.theme-ember .grid.ctrl-cols-4,
.theme-ember .grid.ctrl-cols-2.ctrl-size-sm,
.theme-ember .grid.ctrl-cols-2.ctrl-size-std,
.theme-ember .grid.ctrl-cols-2.ctrl-size-lg,
.theme-ember .grid.ctrl-cols-4.ctrl-size-sm,
.theme-ember .grid.ctrl-cols-4.ctrl-size-std,
.theme-ember .grid.ctrl-cols-4.ctrl-size-lg {
  order: 3;
  flex: 0 0 auto;
  height: auto;
  grid-auto-rows: 184rpx;
  gap: 6rpx;
  padding: 17rpx 14rpx;
  box-sizing: border-box;
  margin-bottom: 8rpx;
  border-radius: 56rpx;
  background: #ffffff;
  box-shadow: 0 12rpx 30rpx rgba(24, 27, 34, 0.09);
  --gicon: 58rpx;
  --glabel: 22rpx;
  --ggap: 26rpx;
  --gpad: 0rpx;
}
.theme-ember .grid { grid-template-columns: 1fr 1fr; grid-template-rows: 1fr 1fr; }
.theme-ember .grid.ctrl-cols-2 { grid-template-columns: 1fr 1fr; grid-template-rows: 1fr 1fr; }
.theme-ember .grid.ctrl-cols-4 { grid-template-columns: repeat(4, 1fr); grid-template-rows: 1fr; }
.theme-ember .grid .gcard {
  position: relative;
  flex-direction: column;
  align-items: center;
  justify-content: flex-start;
  padding: 33rpx 4rpx 0;
  gap: 26rpx;
  border-radius: 30rpx;
  clip-path: none;
  border: none;
  background: transparent;
  box-shadow: none;
  transition: transform 0.14s ease;
}
.theme-ember .grid .gcard::before {
  content: "";
  position: absolute;
  z-index: 0;
  top: 12rpx;
  left: 50%;
  width: 100rpx;
  height: 100rpx;
  margin-left: -50rpx;
  border-radius: 50%;
  background: #f2f3f5;
  transition: background 0.16s ease, box-shadow 0.16s ease;
}
.theme-ember .grid .gcard:not(.inflight):not(.cooling):not(.hit) {
  background: transparent;
  box-shadow: none;
}
.theme-ember .grid .gicon {
  position: relative;
  z-index: 1;
  filter: brightness(0);
  opacity: 0.9;
}
.theme-ember .grid .glabel {
  position: relative;
  z-index: 1;
  color: #4b5058;
  font-weight: 600;
  font-style: normal;
  letter-spacing: 0;
  text-shadow: none;
}
.theme-ember .grid .gcard:active {
  transform: scale(0.94);
  background: transparent;
  box-shadow: none;
}
.theme-ember .grid .gcard:active::before {
  background: #e9ff00;
  box-shadow: 0 6rpx 16rpx rgba(206, 226, 0, 0.28);
}
.theme-ember .grid .gcard:active .gicon { filter: brightness(0); opacity: 1; }
.theme-ember .grid .gcard.inflight,
.theme-ember .grid .gcard.cooling {
  background: transparent;
  border: none;
  box-shadow: none;
}
.theme-ember .grid .gcard.inflight::before,
.theme-ember .grid .gcard.cooling::before {
  background: #e9ff00;
  box-shadow: 0 6rpx 16rpx rgba(206, 226, 0, 0.26);
}
.theme-ember .grid .gcard.inflight .gicon,
.theme-ember .grid .gcard.cooling .gicon {
  filter: brightness(0);
  opacity: 1;
}
.theme-ember .grid .gcard.hit {
  background: transparent;
  border: none;
  animation: none;
  transform: scale(0.93);
  box-shadow: none;
}
.theme-ember .grid .gcard.hit::before {
  background: #e9ff00;
  box-shadow: 0 0 0 6rpx rgba(233, 255, 0, 0.30), 0 6rpx 18rpx rgba(206, 226, 0, 0.30);
}
.theme-ember .grid .gcard.hit .gicon {
  filter: brightness(0);
  opacity: 1;
}
.theme-ember .grid .gcard.inflight .glabel,
.theme-ember .grid .gcard.cooling .glabel,
.theme-ember .grid .gcard.hit .glabel {
  color: #17181a;
  text-shadow: none;
}
.theme-ember .grid.ctrl-icon-only .gcard {
  justify-content: center;
  padding: 0;
}
.theme-ember .grid.ctrl-icon-only .gcard::before {
  top: 50%;
  margin-top: -50rpx;
}

/* 空调区域：白色大圆角卡片 + 浅灰内嵌区 + 圆形按键 */
.theme-ember .ac-foot-row { display: contents; }
.theme-ember .ac-card {
  order: 4;
  flex: 0 0 336rpx;
  height: 336rpx;
  min-height: 0;
  margin-bottom: 10rpx;
  padding: 16rpx 18rpx 14rpx;
  border: none;
  border-radius: 44rpx;
  background: #ffffff;
  box-shadow: 0 16rpx 36rpx rgba(24, 27, 34, 0.09);
}
.theme-ember .ac-card.dimmed { opacity: 0.5; }
.theme-ember .ac-card.on { border: none; }
.theme-ember .ac-head { margin-bottom: 6rpx; }
.theme-ember .ac-title {
  color: #17181a;
  font-size: 26rpx;
  font-weight: 700;
  letter-spacing: 0;
  text-shadow: none;
}
.theme-ember .ac-snow {
  width: 40rpx;
  height: 40rpx;
  border-radius: 50%;
  background: #f2f3f5;
  border: none;
  box-shadow: none;
}
.theme-ember .ac-snow.on {
  background: #e9ff00;
  border: none;
  box-shadow: none;
}
.theme-ember .ac-snow-i {
  width: 20rpx;
  height: 20rpx;
  filter: brightness(0);
  opacity: 0.72;
}
.theme-ember .ac-snow.on .ac-snow-i {
  filter: brightness(0);
  opacity: 1;
}
.theme-ember .ac-badge {
  background: #f2f3f5;
  border: none;
  color: #6a7078;
  padding: 4rpx 12rpx;
  font-weight: 600;
}
.theme-ember .ac-badge.on {
  background: #e9ff00;
  border: none;
  color: #15170f;
}
.theme-ember .ac-badge.boot {
  background: #fff3d6;
  border: none;
  color: #b45309;
}
.theme-ember .ac-toggle {
  width: 72rpx;
  height: 72rpx;
  border-radius: 50%;
  background: #f1f2f4;
  border: none;
  box-shadow: none;
}
.theme-ember .ac-toggle.on {
  background: #e9ff00;
  border: none;
  box-shadow: 0 8rpx 18rpx rgba(206, 226, 0, 0.30);
}
.theme-ember .ac-toggle:active { transform: scale(0.92); }
.theme-ember .act-ring {
  width: 30rpx;
  height: 30rpx;
  border-radius: 50%;
  border: 3rpx solid #17181a;
  border-top-color: transparent;
}
.theme-ember .act-bar {
  border-radius: 2rpx;
  background: #17181a;
}
.theme-ember .ac-toggle.on .act-ring {
  border-color: #17181a;
  border-top-color: transparent;
}
.theme-ember .ac-toggle.on .act-bar { background: #17181a; }
.theme-ember .ac-split { gap: 12rpx; margin-top: 6rpx; }
.theme-ember .ac-fb {
  width: 192rpx;
  border-radius: 32rpx;
  background: #f4f5f7;
  border: none;
  padding: 8rpx;
}
.theme-ember .ac-t-num {
  color: #17181a;
  font-size: 68rpx;
  font-weight: 800;
  font-style: normal;
  letter-spacing: -2rpx;
  text-shadow: none;
}
.theme-ember .ac-t-unit { color: #6a7078; font-weight: 600; }
.theme-ember .ac-fb-lv { color: #17181a; font-weight: 700; }
.theme-ember .ac-fb-lv.auto { color: #5d6400; }
.theme-ember .ac-fb-ac {
  color: #15170f;
  background: #e9ff00;
  border: none;
  font-weight: 700;
}
.theme-ember .ac-key {
  min-height: 56rpx;
  border-radius: 999rpx;
  background: #f1f2f4;
  border: none;
  box-shadow: 0 3rpx 8rpx rgba(24, 27, 34, 0.05);
  transition: transform 0.1s ease, background 0.15s ease, box-shadow 0.15s ease;
}
.theme-ember .ac-key:active {
  transform: scale(0.92);
  background: #e9ff00;
  box-shadow: none;
}
.theme-ember .ac-key.on,
.theme-ember .ac-key.acc {
  background: #e9ff00;
  border: none;
  box-shadow: 0 6rpx 14rpx rgba(206, 226, 0, 0.26);
}
.theme-ember .ac-key-s {
  color: #17181a;
  font-size: 36rpx;
  font-weight: 700;
}
.theme-ember .ac-key-t {
  color: #17181a;
  font-size: 20rpx;
  font-weight: 700;
  letter-spacing: 0;
  font-style: normal;
}
.theme-ember .ac-key.on .ac-key-s,
.theme-ember .ac-key.on .ac-key-t { color: #15170f; }
.theme-ember .ac-more {
  justify-content: center;
  height: 62rpx;
  margin-top: 10rpx;
  padding: 0 22rpx;
  border: none;
  border-radius: 999rpx;
  background: #1b1d21;
  box-shadow: 0 10rpx 22rpx rgba(24, 27, 34, 0.16);
}
.theme-ember .ac-more:active { opacity: 0.86; transform: scale(0.985); }
.theme-ember .ac-more-t {
  color: #ffffff;
  font-size: 22rpx;
  font-weight: 600;
  font-style: normal;
  letter-spacing: 0.5rpx;
}
.theme-ember .ac-more-arrow {
  display: inline;
  color: #e9ff00;
  font-size: 26rpx;
  margin-left: 4rpx;
}

/* 底部快捷栏：白色长胶囊 + 荧光黄激活项 */
.theme-ember .foot {
  order: 5;
  flex: 0 0 92rpx;
  height: 92rpx;
  flex-direction: row;
  align-items: center;
  gap: 8rpx;
  padding: 8rpx;
  box-sizing: border-box;
  border-radius: 999rpx;
  background: #ffffff;
  box-shadow: 0 12rpx 30rpx rgba(24, 27, 34, 0.10);
}
.theme-ember .foot-row {
  flex: 1 1 0;
  min-width: 0;
  height: 76rpx;
  padding: 0 6rpx;
  border-radius: 999rpx;
  background: #f2f3f5;
  border: none;
  clip-path: none;
  box-shadow: none;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 4rpx;
  transition: transform 0.14s ease, background 0.16s ease;
}
.theme-ember .foot-row:first-child,
.theme-ember .foot-row:active { background: #e9ff00; }
.theme-ember .foot-row:active { transform: scale(0.96); }
.theme-ember .fi-dot {
  width: 24rpx;
  height: 24rpx;
  margin-right: 0;
  border-radius: 0;
  background: transparent !important;
  box-shadow: none !important;
  display: flex;
  align-items: center;
  justify-content: center;
}
.theme-ember .fi-dot::after {
  font-size: 20rpx;
  line-height: 1;
  color: #17181a;
  font-weight: 700;
}
.theme-ember .foot-row:nth-child(1) .fi-dot::after { content: "BT"; font-size: 14rpx; letter-spacing: -0.5rpx; }
.theme-ember .foot-row:nth-child(2) .fi-dot::after { content: "⚙"; font-size: 22rpx; }
.theme-ember .foot-row:nth-child(3) .fi-dot {
  position: relative;
  width: 22rpx;
  height: 22rpx;
}
.theme-ember .foot-row:nth-child(3) .fi-dot::before {
  content: "";
  position: absolute;
  left: 50%;
  top: 4rpx;
  width: 18rpx;
  height: 18rpx;
  margin-left: -9rpx;
  border: 2rpx solid #17181a;
  border-top-color: transparent;
  border-radius: 50%;
  box-sizing: border-box;
}
.theme-ember .foot-row:nth-child(3) .fi-dot::after {
  content: "";
  position: absolute;
  left: 50%;
  top: 0rpx;
  width: 2rpx;
  height: 10rpx;
  margin-left: -1rpx;
  border-radius: 2rpx;
  background: #17181a;
  font-size: 0;
}
.theme-ember .foot-row:nth-child(4) .fi-dot::after { content: "❄"; font-size: 20rpx; }
.theme-ember .dot-blue::after,
.theme-ember .dot-purple::after { color: #17181a; }
.theme-ember .fi-t {
  flex: 0 0 auto;
  color: #17181a;
  font-size: 20rpx;
  font-weight: 600;
  letter-spacing: 0;
}
.theme-ember .fi-arrow,
.theme-ember .fi-val { display: none; }

/* 弹窗与主题/布局面板同步为参考图浅色风格 */
.theme-ember .ac-dlg-mask { background: rgba(20, 22, 26, 0.34); }
.theme-ember .ac-dlg {
  background: #ffffff;
  border: none;
  border-radius: 44rpx;
  box-shadow: 0 30rpx 80rpx rgba(24, 27, 34, 0.22);
  color: #17181a;
}
.theme-ember .ac-dlg::before { display: none; }
.theme-ember .ac-dlg.theme-dlg {
  background: #ffffff !important;
  border: none !important;
  box-shadow: 0 30rpx 80rpx rgba(24, 27, 34, 0.22) !important;
  color: #17181a;
}
.theme-ember .theme-dlg .ad-title { color: #17181a !important; }
.theme-ember .theme-dlg .ad-badge {
  background: #e9ff00 !important;
  border-color: transparent !important;
}
.theme-ember .theme-dlg .ad-ico { color: #17181a !important; }
.theme-ember .theme-dlg .ad-close {
  background: #f1f2f4 !important;
  border-color: transparent !important;
}
.theme-ember .theme-dlg .ad-close-t { color: #17181a !important; }
.theme-ember .theme-sec-title { color: rgba(23, 24, 26, 0.5); }
.theme-ember .color-item,
.theme-ember .font-item,
.theme-ember .seg-btn,
.theme-ember .order-item {
  background: #f4f5f7;
  border: 1rpx solid transparent;
}
.theme-ember .color-item.active,
.theme-ember .font-item.active,
.theme-ember .seg-btn.active {
  background: #e9ff00;
  border-color: #17181a;
  box-shadow: none;
}
.theme-ember .color-name,
.theme-ember .font-item-name { color: rgba(23, 24, 26, 0.58); }
.theme-ember .color-item.active .color-name,
.theme-ember .font-item.active .font-item-name { color: #17181a; font-weight: 700; }
.theme-ember .font-item-demo { color: #17181a; }
.theme-ember .seg-t { color: #6a7078; }
.theme-ember .seg-btn.active .seg-t { color: #17181a; }
.theme-ember .theme-done {
  background: #1b1d21;
  box-shadow: 0 10rpx 24rpx rgba(24, 27, 34, 0.20);
}
.theme-ember .theme-done-t { color: #e9ff00; }
.theme-ember .order-icon { filter: brightness(0); opacity: 0.82; }
.theme-ember .order-name { color: #17181a; }
.theme-ember .order-arrow {
  background: #ffffff;
  border: none;
  box-shadow: 0 4rpx 10rpx rgba(24, 27, 34, 0.08);
}
.theme-ember .order-arrow-t { color: #17181a; }
.theme-ember .ctrl-reset {
  background: #f4f5f7;
  border: none;
}
.theme-ember .ac-dlg .ad-fb { background: #f4f5f7; border: none; border-radius: 28rpx; }
.theme-ember .ac-dlg .ad-key {
  background: #f1f2f4;
  border: none;
  border-radius: 999rpx;
}
.theme-ember .ac-dlg .ad-key.on { background: #e9ff00; }

/* ================= 黑 / 灰 / 紫：默认车图去白边并与背景融合 ================= */
.theme-obsidian .hero-car,
.theme-graphite .hero-car,
.theme-violet .hero-car {
  -webkit-mask-image: none;
  mask-image: none;
}
.theme-obsidian .hero-car {
  filter: var(--car-filter) drop-shadow(0 28rpx 40rpx rgba(0, 0, 0, 0.60));
}
.theme-graphite .hero-car {
  filter: var(--car-filter) drop-shadow(0 24rpx 36rpx rgba(0, 0, 0, 0.48));
}
.theme-violet .hero-car {
  filter: var(--car-filter) drop-shadow(0 22rpx 34rpx rgba(124, 58, 237, 0.18));
}

/* ================= 紫主题：安卓桌面式完全模块化布局 ================= */
.vd-top {
  flex: none;
  align-items: center;
  position: relative;
  z-index: 20;
}
.vd-top-r {
  display: flex;
  align-items: center;
  gap: 10rpx;
}
.vd-edit-btn,
.vd-reset-btn {
  height: 64rpx;
  padding: 0 20rpx;
  border-radius: 999rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  box-sizing: border-box;
  border: 4rpx solid #ffffff;
  transition: transform 0.12s ease, box-shadow 0.12s ease;
}
.vd-edit-btn {
  background: linear-gradient(135deg, #7c3aed, #a855f7);
  box-shadow: 0 6rpx 0 rgba(124, 58, 237, 0.30), 0 10rpx 18rpx rgba(124, 58, 237, 0.18);
}
.vd-edit-btn.on {
  background: linear-gradient(135deg, #ff5fa2, #7c3aed);
  box-shadow: 0 3rpx 0 rgba(124, 58, 237, 0.30);
  transform: translateY(3rpx);
}
.vd-reset-btn {
  background: #ffffff;
  box-shadow: 0 5rpx 0 rgba(124, 58, 237, 0.20);
}
.vd-edit-btn:active,
.vd-reset-btn:active {
  transform: scale(0.95);
}
.vd-edit-t,
.vd-reset-t {
  font-size: 21rpx;
  font-weight: 800;
  color: #ffffff;
  line-height: 1;
}
.vd-reset-t { color: #5b21b6; }
.vd-tip {
  flex: none;
  display: block;
  text-align: center;
  font-size: 19rpx;
  color: #6d28d9;
  padding: 2rpx 0 8rpx;
}
.vd-scroll {
  flex: 1;
  height: 0;
  min-height: 0;
  width: 100%;
  position: relative;
  z-index: 1;
}
.vd-canvas {
  position: relative;
  width: 100%;
  box-sizing: border-box;
  padding-bottom: 24rpx;
}
.vd-module {
  position: absolute;
  box-sizing: border-box;
  transition: left 0.12s ease, top 0.12s ease, width 0.12s ease, height 0.12s ease;
}
.vd-module.dragging {
  transition: none;
}
.vd-module.editing {
  outline: 3rpx dashed rgba(124, 58, 237, 0.55);
  outline-offset: 3rpx;
  border-radius: 30rpx;
}
.vd-edit-mask {
  position: absolute;
  left: 0;
  top: 0;
  right: 0;
  bottom: 0;
  z-index: 2;
  border-radius: 28rpx;
  background: rgba(245, 237, 255, 0.10);
}
.vd-drag-handle {
  position: absolute;
  left: 50%;
  top: -10rpx;
  transform: translateX(-50%);
  z-index: 8;
  width: 112rpx;
  height: 38rpx;
  border-radius: 999rpx;
  background: linear-gradient(135deg, #7c3aed, #ff5fa2);
  border: 4rpx solid #ffffff;
  box-shadow: 0 5rpx 10rpx rgba(124, 58, 237, 0.28);
  display: flex;
  align-items: center;
  justify-content: center;
}
.vd-drag-dots {
  color: #ffffff;
  font-size: 20rpx;
  line-height: 1;
  letter-spacing: 2rpx;
  font-weight: 800;
}
.vd-resize-handle {
  position: absolute;
  right: -8rpx;
  bottom: -8rpx;
  z-index: 8;
  width: 46rpx;
  height: 46rpx;
  border-radius: 50%;
  background: #7c3aed;
  border: 5rpx solid #ffffff;
  box-shadow: 0 4rpx 10rpx rgba(124, 58, 237, 0.30);
  box-sizing: border-box;
}
.vd-resize-handle::after {
  content: "";
  position: absolute;
  right: 7rpx;
  bottom: 7rpx;
  width: 12rpx;
  height: 12rpx;
  border-right: 4rpx solid #ffffff;
  border-bottom: 4rpx solid #ffffff;
  border-radius: 2rpx;
}

/* 车辆图片模块 */
.vd-mod-car {
  display: flex;
  align-items: center;
  justify-content: center;
  overflow: hidden;
  border-radius: 30rpx;
}
.vd-mod-car .vd-car-img {
  position: static;
  width: 100%;
  height: 100%;
  margin: 0;
  -webkit-mask-image: none;
  mask-image: none;
  filter: var(--car-filter) drop-shadow(0 18rpx 26rpx rgba(124, 58, 237, 0.18));
}
.vd-mod-car .vd-car-bg {
  position: static;
  width: 100%;
  height: 100%;
  border-radius: 30rpx;
}

/* 状态显示模块 */
.vd-status-card {
  width: 100%;
  height: 100%;
  box-sizing: border-box;
  padding: 14rpx 14rpx 12rpx;
  border-radius: 30rpx;
  border: 4rpx solid #ffffff;
  background: linear-gradient(160deg, rgba(var(--car-rgb, 180, 120, 250), 0.18) 0%, #ffffff 44%, #f8f0ff 100%);
  box-shadow: 0 8rpx 0 rgba(124, 58, 237, 0.16), 0 14rpx 24rpx rgba(124, 58, 237, 0.12);
  display: flex;
  flex-direction: column;
  gap: 6rpx;
  overflow: hidden;
}
.vd-status-row {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 6rpx;
  flex: none;
}
.vd-status-card .hs-engine,
.vd-status-card .hs-pill {
  height: 34rpx;
  padding: 0 8rpx;
  border-radius: 999rpx;
  background: #f3eaff;
  border: 2rpx solid rgba(124, 58, 237, 0.14);
  box-shadow: none;
  color: #35195f;
  backdrop-filter: none;
}
.vd-status-card .hs-engine-text,
.vd-status-card .hs-pill-text {
  font-size: 18rpx;
  font-weight: 800;
  color: #35195f;
  line-height: 1;
}
.vd-status-card .hs-pill.unlocked {
  background: #fff1f7;
  border-color: rgba(255, 95, 162, 0.35);
}
.vd-status-card .hs-pill.unlocked .hs-pill-text { color: #be185d; }
.vd-status-card .hs-pill.unknown { opacity: 0.7; }
.vd-status-card .cloud-hint {
  margin: 0;
  padding: 3rpx 9rpx;
  border-radius: 999rpx;
  font-size: 16rpx;
  line-height: 1.2;
  background: #f3eaff;
  color: #5b21b6;
  border: 2rpx solid rgba(124, 58, 237, 0.14);
}
.vd-status-card .cloud-hint.warn { color: #be185d; background: #fff1f7; }
.vd-status-card .hs-sub {
  flex: none;
  margin: 0;
  font-size: 17rpx;
  line-height: 1.2;
}
.vd-status-conn {
  flex-wrap: nowrap;
}
.vd-update-text {
  margin-left: auto;
  font-size: 16rpx;
  color: #6b4b9e;
  white-space: nowrap;
}
.vd-status-card .sig-bars {
  height: 30rpx;
  padding: 0 6rpx;
  border-radius: 999rpx;
  background: #f3eaff;
  border: 2rpx solid rgba(124, 58, 237, 0.14);
  display: flex;
  align-items: flex-end;
  gap: 2rpx;
  box-shadow: none;
}
.vd-status-card .sd {
  height: 30rpx;
  padding: 0 8rpx;
  border-radius: 999rpx;
  background: #f3eaff;
  border: 2rpx solid rgba(124, 58, 237, 0.14);
  color: #6b4b9e;
  font-size: 16rpx;
  font-weight: 700;
  display: flex;
  align-items: center;
  box-shadow: none;
}
.vd-status-card .sd.on {
  background: #7c3aed;
  color: #ffffff;
  border-color: #7c3aed;
}
.vd-status-meta {
  display: grid;
  grid-template-columns: 1fr 1fr 1fr;
  gap: 6rpx;
  margin-top: auto;
  flex: none;
}
.vd-status-card .hm-cell {
  flex: none;
  min-width: 0;
  min-height: 0;
  height: 46rpx;
  padding: 0 2rpx;
  margin: 0;
  border-radius: 16rpx;
  background: #f4ecff;
  border: none;
  box-shadow: none;
  backdrop-filter: none;
  display: flex;
  align-items: center;
  justify-content: center;
  overflow: hidden;
}
.vd-status-card .hm-val {
  font-size: 19rpx;
  font-weight: 800;
  line-height: 1;
  white-space: nowrap;
}
.vd-status-card .hm-cell.warn .hm-val { color: #dc2626; }
.vd-status-card .hm-val.green { color: #16a34a; }
.vd-status-card .hm-val.dim { color: #8b7aa8; }
.vd-status-card .hm-val.orange { color: #ea580c; }

/* 车辆控制模块 */
.vd-mod-ctrl { overflow: visible; }
.vd-ctrl-wrap {
  position: relative;
  width: 100%;
  height: 100%;
}
.vd-ctrl-layout-btn {
  position: absolute;
  top: -10rpx;
  right: 2rpx;
  z-index: 6;
  height: 26rpx;
  padding: 0 10rpx;
  border-radius: 999rpx;
  background: #7c3aed;
  border: 2rpx solid #ffffff;
  box-shadow: 0 2rpx 6rpx rgba(124, 58, 237, 0.28);
  display: flex;
  align-items: center;
  justify-content: center;
}
.vd-ctrl-layout-t {
  font-size: 15rpx;
  line-height: 1;
  font-weight: 800;
  color: #ffffff;
}
.vd-ctrl-grid {
  position: static;
  margin: 0;
  padding: 0;
  width: 100%;
  height: 100%;
  box-sizing: border-box;
  display: grid;
  grid-template-columns: 1fr 1fr;
  grid-template-rows: 1fr 1fr;
  gap: 8rpx;
}
.vd-ctrl-grid.ctrl-cols-4 {
  grid-template-columns: repeat(4, 1fr);
  grid-template-rows: 1fr;
  gap: 6rpx;
}
.vd-ctrl-grid.ctrl-cols-4 .glabel { font-size: 16rpx; }
.vd-ctrl-grid.ctrl-cols-4 .gicon { width: 38rpx; height: 38rpx; }
.vd-ctrl-grid.ctrl-size-sm .gicon { width: 36rpx; height: 36rpx; }
.vd-ctrl-grid.ctrl-size-sm .glabel { font-size: 16rpx; }
.vd-ctrl-grid.ctrl-size-lg .gicon { width: 56rpx; height: 56rpx; }
.vd-ctrl-grid.ctrl-size-lg .glabel { font-size: 22rpx; }
.vd-ctrl-grid.ctrl-icon-only .gicon { width: 58rpx; height: 58rpx; }
.vd-ctrl-grid.ctrl-cols-4.ctrl-icon-only .gicon { width: 44rpx; height: 44rpx; }
.vd-ctrl-grid .gcard {
  width: auto;
  height: auto;
  min-width: 0;
  min-height: 0;
  margin: 0;
  padding: 2rpx;
  box-sizing: border-box;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 2rpx;
}
.vd-ctrl-grid .gicon {
  width: 46rpx;
  height: 46rpx;
  flex: none;
}
.vd-ctrl-grid .glabel {
  font-size: 19rpx;
  line-height: 1.1;
  white-space: nowrap;
}

/* 空调模块 */
.vd-mod-ac { overflow: visible; }
.vd-mod-ac .vd-ac-card {
  flex: none;
  width: 100%;
  height: 100%;
  margin: 0;
  padding: 12rpx 14rpx 10rpx;
  box-sizing: border-box;
  overflow: hidden;
}
.vd-mod-ac .ac-head { margin-bottom: 4rpx; flex: none; }
.vd-mod-ac .ac-title { font-size: 23rpx; }
.vd-mod-ac .ac-badge { font-size: 16rpx; padding: 3rpx 9rpx; }
.vd-mod-ac .ac-snow { width: 36rpx; height: 36rpx; }
.vd-mod-ac .ac-snow-i { width: 22rpx; height: 22rpx; }
.vd-mod-ac .ac-toggle { width: 74rpx; height: 38rpx; }
.vd-mod-ac .ac-fb { width: 190rpx; padding: 4rpx; }
.vd-mod-ac .ac-t-num { font-size: 48rpx; line-height: 1; }
.vd-mod-ac .ac-key { height: 42rpx; min-width: 54rpx; padding: 0 8rpx; }
.vd-mod-ac .ac-more { flex: none; padding: 6rpx 8rpx; margin-top: 4rpx; }
.vd-mod-ac .ac-more-t { font-size: 20rpx; }

/* 快捷入口模块 */
.vd-foot-panel {
  position: static;
  width: 100%;
  height: 100%;
  box-sizing: border-box;
  flex: none;
  display: grid;
  grid-template-columns: 1fr 1fr;
  grid-template-rows: 1fr 1fr;
  gap: 8rpx;
}
.vd-foot-panel .foot-row {
  width: auto;
  height: auto;
  min-height: 0;
  margin: 0;
  padding: 2rpx 12rpx;
  box-sizing: border-box;
  flex: none;
  display: flex;
  align-items: center;
  gap: 6rpx;
  overflow: hidden;
}
.vd-foot-panel .fi-t { font-size: 21rpx; }
.vd-foot-panel .fi-val { font-size: 18rpx; }
.vd-foot-panel .fi-arrow { font-size: 20rpx; }

/* ---------- 紫主题：背景图 + 精细胶囊模块 ---------- */
.theme-violet { position: relative; }
.vd-bg-img {
  position: absolute;
  left: 0;
  top: 0;
  width: 100%;
  height: 100%;
  z-index: 0;
  opacity: 0.58;
  pointer-events: none;
}
.vd-bg-shade {
  position: absolute;
  left: 0;
  top: 0;
  right: 0;
  bottom: 0;
  z-index: 0;
  pointer-events: none;
  background: linear-gradient(180deg, rgba(6, 8, 14, 0.48) 0%, rgba(6, 8, 14, 0.58) 55%, rgba(6, 8, 14, 0.74) 100%);
}
.theme-ember .vd-bg-img,
.theme-violet .vd-bg-img { opacity: 0.65; }
.theme-ember .vd-bg-shade {
  background: linear-gradient(180deg, rgba(238, 240, 243, 0.45) 0%, rgba(238, 240, 243, 0.66) 55%, rgba(238, 240, 243, 0.80) 100%);
}
.theme-violet .vd-bg-shade {
  background: linear-gradient(180deg, rgba(248, 242, 255, 0.28) 0%, rgba(248, 242, 255, 0.58) 55%, rgba(248, 242, 255, 0.72) 100%);
}
.app.has-vd-bg::before,
.app.has-vd-bg::after {
  opacity: 0.35;
}
.vd-scroll { position: relative; z-index: 1; }
.vd-tip { position: relative; z-index: 2; }
.vd-module.capsule { border-radius: 30rpx; }
.vd-module.capsule-bordered {
  background: linear-gradient(160deg, rgba(var(--car-rgb, 180, 120, 250), 0.20) 0%, #ffffff 46%, #f8f0ff 100%);
  border: 4rpx solid #ffffff;
  box-shadow: 0 6rpx 0 rgba(124, 58, 237, 0.16), 0 10rpx 20rpx rgba(124, 58, 237, 0.10);
}
.vd-module.borderless {
  background: transparent !important;
  border: none !important;
  box-shadow: none !important;
}
.vd-module.vd-mod-ac.capsule-bordered {
  background: transparent;
  border: none;
  box-shadow: none;
}
.vd-module.vd-mod-ac.borderless .vd-ac-card {
  border: none !important;
  box-shadow: none !important;
  background: rgba(255, 255, 255, 0.56) !important;
}
.vd-mod-st_engine,
.vd-mod-st_lock,
.vd-mod-st_update,
.vd-mod-st_signal,
.vd-mod-st_channel,
.vd-mod-st_cloud,
.vd-mod-st_voltage,
.vd-mod-st_rpm,
.vd-mod-st_door,
.vd-mod-ft_ble,
.vd-mod-ft_settings,
.vd-mod-ft_stop,
.vd-mod-ft_ac {
  border-radius: 999rpx;
}
.vd-cap-inner {
  width: 100%;
  height: 100%;
  box-sizing: border-box;
  padding: 0 10rpx;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 6rpx;
  overflow: hidden;
}
.vd-cap-inner .hs-engine,
.vd-cap-inner .hs-pill {
  height: auto;
  padding: 0;
  background: transparent !important;
  border: none !important;
  box-shadow: none !important;
  backdrop-filter: none;
  display: flex;
  align-items: center;
  gap: 5rpx;
}
.vd-cap-inner .hs-dot { flex: none; }
.vd-cap-inner .hs-engine-text,
.vd-cap-inner .hs-pill-text {
  font-size: 20rpx;
  font-weight: 800;
  line-height: 1;
  color: #35195f;
  white-space: nowrap;
}
.vd-cap-inner .hs-pill.unlocked .hs-pill-text { color: #be185d; }
.vd-cap-inner .sd {
  height: auto;
  padding: 0;
  background: transparent !important;
  border: none !important;
  box-shadow: none !important;
  color: #35195f;
  font-size: 20rpx;
  font-weight: 800;
}
.vd-cap-inner .sig-bars {
  height: 32rpx;
  padding: 0;
  background: transparent !important;
  border: none !important;
  box-shadow: none !important;
  display: flex;
  align-items: flex-end;
  gap: 3rpx;
}
.vd-cap-inner .sd.on {
  background: #7c3aed;
  color: #ffffff;
  padding: 0 8rpx;
  border-radius: 999rpx;
}
.vd-cap-inner .cloud-hint,
.vd-cap-inner .unbound-inline {
  margin: 0;
  padding: 3rpx 10rpx;
  border-radius: 999rpx;
  font-size: 18rpx;
  line-height: 1.2;
  background: #fff1f7;
  color: #be185d;
  border: 2rpx solid rgba(255, 95, 162, 0.35);
}
.vd-cap-dot {
  width: 12rpx;
  height: 12rpx;
  border-radius: 50%;
  flex: none;
  background: #c4b5d8;
}
.vd-cap-dot.on { background: #22c55e; box-shadow: 0 0 8rpx rgba(34, 197, 94, 0.65); }
.vd-cap-text {
  font-size: 20rpx;
  font-weight: 800;
  color: #35195f;
  line-height: 1;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}
.vd-cap-sub { font-size: 18rpx; font-weight: 700; color: #6b4b9e; }
.vd-cap-text.dim { color: #8b7aa8; }
.vd-cap-text.green { color: #16a34a; }
.vd-cap-text.warn { color: #dc2626; }
.vd-cap-text.orange { color: #ea580c; }

/* 控制胶囊 */
.vd-module.vd-cap-ctrl,
.vd-cap-ctrl {
  width: 100%;
  height: 100%;
  margin: 0;
  padding: 6rpx;
  box-sizing: border-box;
  border: none !important;
  background: transparent !important;
  box-shadow: none !important;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 4rpx;
  overflow: hidden;
}
.vd-cap-ctrl .gicon {
  width: 46rpx;
  height: 46rpx;
  flex: none;
  filter: brightness(0);
  opacity: 0.82;
}
.vd-cap-ctrl .glabel {
  font-size: 20rpx;
  line-height: 1.1;
  font-weight: 800;
  color: #35195f;
  white-space: nowrap;
  text-shadow: none;
}
.vd-cap-ctrl.vd-ctrl-sm .gicon { width: 36rpx; height: 36rpx; }
.vd-cap-ctrl.vd-ctrl-sm .glabel { font-size: 17rpx; }
.vd-cap-ctrl.vd-ctrl-lg .gicon { width: 58rpx; height: 58rpx; }
.vd-cap-ctrl.vd-ctrl-lg .glabel { font-size: 23rpx; }
.vd-cap-ctrl.vd-ctrl-icononly .gicon { width: 58rpx; height: 58rpx; }

/* 快捷入口胶囊 */
.vd-module.vd-cap-foot,
.vd-cap-foot {
  width: 100%;
  height: 100%;
  margin: 0;
  padding: 0 12rpx;
  box-sizing: border-box;
  border: none !important;
  background: transparent !important;
  box-shadow: none !important;
  display: flex;
  align-items: center;
  gap: 8rpx;
  overflow: hidden;
}
.vd-cap-foot .fi-dot { flex: none; }
.vd-cap-foot .fi-t {
  font-size: 22rpx;
  font-weight: 800;
  color: #35195f;
  white-space: nowrap;
}
.vd-cap-foot .fi-val {
  font-size: 18rpx;
  color: #6b4b9e;
  white-space: nowrap;
}
.vd-cap-foot .fi-arrow {
  margin-left: auto;
  font-size: 22rpx;
  color: #7c3aed;
}

/* 边框开关按钮 */
.vd-frame-toggle {
  position: absolute;
  left: -8rpx;
  top: -8rpx;
  z-index: 9;
  width: 40rpx;
  height: 40rpx;
  border-radius: 50%;
  background: #ffffff;
  border: 3rpx solid #7c3aed;
  box-shadow: 0 3rpx 8rpx rgba(124, 58, 237, 0.25);
  display: flex;
  align-items: center;
  justify-content: center;
  box-sizing: border-box;
}
.vd-frame-ico {
  font-size: 21rpx;
  line-height: 1;
  color: #7c3aed;
  font-weight: 800;
}
.vd-module.vd-is-hidden {
  display: none !important;
}
.vd-module.vd-is-hidden.editing {
  display: block !important;
  opacity: 0.42;
}
.vd-hide-toggle {
  position: absolute;
  right: -8rpx;
  top: -8rpx;
  z-index: 9;
  width: 40rpx;
  height: 40rpx;
  border-radius: 50%;
  background: #ffffff;
  border: 3rpx solid #ff5fa2;
  box-shadow: 0 3rpx 8rpx rgba(255, 95, 162, 0.25);
  display: flex;
  align-items: center;
  justify-content: center;
  box-sizing: border-box;
}
.vd-hide-ico {
  font-size: 19rpx;
  line-height: 1;
  color: #be185d;
  font-weight: 800;
}
</style>
