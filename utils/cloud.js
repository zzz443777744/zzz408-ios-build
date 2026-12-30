import mqtt from "@/utils/mqtt.min.js";

let client = null;
let clientKey = "";
let connected = false;
let handlers = {};
let seq = 0;
const pendingAcks = new Map();

const DEFAULT_WSS_PORT = 8084;

function createUniWebsocket(url, protocols) {
  const proto = (protocols && protocols.length) ? protocols : ["mqtt"];
  const ws = {
    CONNECTING: 0, OPEN: 1, CLOSING: 2, CLOSED: 3,
    readyState: 0, binaryType: "arraybuffer", bufferedAmount: 0,
    onopen: null, onclose: null, onerror: null, onmessage: null
  };
  let task = null;
  const fire = (name, ev) => {
    const fn = ws["on" + name];
    if (typeof fn === "function") {
      try { fn.call(ws, ev); } catch (e) {}
    }
  };
  ws.send = function(data) {
    if (!task || ws.readyState !== 1) throw new Error("websocket not open");
    let payload = data;
    if (ArrayBuffer.isView(data)) payload = data.buffer.slice(data.byteOffset, data.byteOffset + data.byteLength);
    task.send({
      data: payload,
      success() {},
      fail(err) { fire("error", err || { message: "send fail" }); }
    });
  };
  ws.close = function() {
    if (ws.readyState >= 2) return;
    ws.readyState = 2;
    if (!task) {
      ws.readyState = 3;
      fire("close", { code: 1006, reason: "", wasClean: false });
      return;
    }
    task.close({
      code: 1000, reason: "",
      success() {},
      fail() { ws.readyState = 3; fire("close", { code: 1006, reason: "", wasClean: false }); }
    });
  };
  try {
    task = uni.connectSocket({
      url: url,
      protocols: proto,
      success() {},
      fail(err) {
        ws.readyState = 3;
        fire("error", err || { message: "connect fail" });
        fire("close", { code: 1006, reason: "", wasClean: false });
      }
    });
    task.onOpen((res) => { ws.readyState = 1; fire("open", res || { type: "open" }); });
    task.onMessage((res) => {
      let d = res ? res.data : null;
      if (d && typeof d === "object" && d.data !== undefined && !(d instanceof ArrayBuffer) && !ArrayBuffer.isView(d)) d = d.data;
      fire("message", { data: d, type: "message" });
    });
    task.onError((err) => { fire("error", err || { message: "websocket error" }); });
    task.onClose((res) => {
      ws.readyState = 3;
      fire("close", res || { code: 1006, reason: "", wasClean: false });
    });
  } catch (e) {
    ws.readyState = 3;
    setTimeout(() => {
      fire("error", e);
      fire("close", { code: 1006, reason: "", wasClean: false });
    }, 0);
  }
  return ws;
}

function buildMqttOptions(opts) {
  const o = Object.assign({ forceNativeWebSocket: true }, opts || {});
  const isApp = typeof plus !== "undefined" || typeof window === "undefined";
  if (isApp && typeof uni !== "undefined" && typeof uni.connectSocket === "function") {
    o.createWebsocket = createUniWebsocket;
  }
  return o;
}


function devKeyOf(p) {
  return p ? [p.host || "", p.port || DEFAULT_WSS_PORT, p.dev || ""].join("|") : "";
}
function topicOf(p, suffix) {
  return "car/" + p.dev + "/" + suffix;
}
export function buildWssUrl(p) {
  const port = p.port || DEFAULT_WSS_PORT;
  return "wss://" + p.host + ":" + port + "/mqtt";
}
function parseJson(txt) {
  try { return JSON.parse(txt); } catch (e) { return null; }
}

const HOST_RE = /^[A-Za-z0-9](?:[A-Za-z0-9.-]*[A-Za-z0-9])?$/;
const DEV_RE = /^[A-Za-z0-9_-]{1,32}$/;
function normalizeBindObj(o) {
  if (!o || typeof o !== "object") return null;
  const host = String(o.h == null ? "" : o.h).trim();
  const dev = String(o.d == null ? "" : o.d).trim();
  const appUser = String(o.a == null ? "" : o.a).trim();
  const appPass = String(o.k == null ? "" : o.k);
  if (!host || !dev || !appUser || !appPass) return null;
  if (!HOST_RE.test(host) || host.indexOf("..") >= 0 || host.length > 253) return null;
  if (!DEV_RE.test(dev)) return null;
  let port = DEFAULT_WSS_PORT;
  if (o.p !== undefined && o.p !== null && o.p !== "") {
    port = Number(o.p);
    if (!Number.isInteger(port) || port < 1 || port > 65535) return null;
  }
  const out = Object.assign({}, o, { h: host, p: port, d: dev, a: appUser, k: appPass });
  if (o.sa != null) out.sa = String(o.sa).trim();
  if (o.sk != null) out.sk = String(o.sk);
  if (o.b != null) out.b = String(o.b).trim();
  return out;
}
export function parseBindCode(raw) {
  if (!raw) return null;
  let json = String(raw).trim();
  try {
    const obj = normalizeBindObj(JSON.parse(json));
    if (obj) return obj;
  } catch (e) {   }
  try {
    const bytes = b64Decode(json);
    let text = "";
    for (let i = 0; i < bytes.length; i++) text += String.fromCharCode(bytes[i]);
    const obj = normalizeBindObj(JSON.parse(text));
    if (obj) return obj;
  } catch (e2) {   }
  return null;
}

export function mqttConnect(params, h) {
  handlers = h || {};
  if (!params || !params.host || !params.dev || !params.appUser) return false;
  const key = devKeyOf(params);
  if (client && clientKey === key) {
    if (connected) {
      if (handlers.onConnect) handlers.onConnect();
      return true;
    }
    if (client.reconnecting) {
      // 切后台后系统可能已断开 WebSocket，mqtt.js 正在等待 reconnectPeriod（5 秒）；
      // 回到前台调用 connect 时立即触发重连，不等定时器
      console.log("[MQTT] stale client reconnect now");
      try { client.reconnect(); } catch (e) {   }
      return true;
    }
  }
  mqttDisconnect();
  clientKey = key;
  connected = false;

  const cid = "app_" + params.dev + "_" + (params.isShare ? "s_" : "m_") + Math.random().toString(36).slice(2, 8);
  const c = mqtt.connect(buildWssUrl(params), buildMqttOptions({
    clientId: cid,
    username: params.appUser,
    password: params.appPass || "",
    clean: true,
    // keepalive 60 秒：异常断网约 90 秒 EMQX 发 LWT 离线，避免 APP 长时间误显示在线
    keepalive: 60,
    reconnectPeriod: 5000,
    connectTimeout: 10000,
    protocolVersion: 5,
    resubscribe: true
  }));
  client = c;

  c.on("connect", () => {
    if (client !== c) return;
    connected = true;
    c.subscribe(
      [topicOf(params, "status"), topicOf(params, "online"), topicOf(params, "ack")],
      { qos: 1 },
      (err) => {
        if (err) console.warn("[MQTT] subscribe err", err);
        if (client !== c) return;
        if (handlers.onConnect) handlers.onConnect();

        publishCmd(params, { sync: true }, true);
      }
    );
  });
  c.on("message", (topic, payload) => {
    if (client !== c) return;
    const txt = payload ? payload.toString() : "";
    if (topic === topicOf(params, "status")) {
      const obj = parseJson(txt);
      if (obj && typeof obj === "object" && handlers.onStatus) handlers.onStatus(obj);
    } else if (topic === topicOf(params, "online")) {
      if (handlers.onOnline) handlers.onOnline(txt === "1" || txt === "true");
    } else if (topic === topicOf(params, "ack")) {
      const obj = parseJson(txt);
      if (obj && pendingAcks.has(obj.id)) {
        const fn = pendingAcks.get(obj.id);
        pendingAcks.delete(obj.id);
        fn(Number(obj.code) || 0);
      }
      if (obj && handlers.onAck) handlers.onAck(obj);
    }
  });
  c.on("disconnect", (pkt) => {
    if (client !== c) return;
    const rc = pkt && pkt.reasonCode;
    if (rc === 142) {
      connected = false;
      try { c.options.reconnectPeriod = 0; } catch (e) {   }
      try { c.end(true); } catch (e) {   }
      if (handlers.onKicked) handlers.onKicked();
    }
  });
  c.on("close", () => {
    if (client !== c) return;
    const was = connected;
    connected = false;
    if (was && handlers.onDisconnect) handlers.onDisconnect();
  });
  c.on("error", (err) => {
    console.warn("[MQTT] error", err && (err.message || err));
    if (handlers.onError) handlers.onError(err);
  });
  return true;
}

export function ownerFp(tok) {
  if (!tok) return "";
  const s = String(tok);
  let h = 5381;
  for (let i = 0; i < s.length; i++) h = (Math.imul(h, 33) + s.charCodeAt(i)) >>> 0;
  return h.toString(16).padStart(8, "0");
}
export function genOwnerToken() {
  const chars = "0123456789abcdef";
  let t = Date.now().toString(16);
  while (t.length < 24) t += chars[Math.floor(Math.random() * 16)];
  return t.slice(0, 24);
}

export function clearBindingStorage() {
  let d = {};
  try { d = uni.getStorageSync("currentDev") || {}; } catch (e) { d = {}; }
  const oldId = uni.getStorageSync("bleAutoDeviceId");
  try { uni.removeStorageSync("currentDev"); } catch (e) {}
  if (d && d.dev) {
    try {
      const devices = uni.getStorageSync("devices") || [];
      if (Array.isArray(devices)) {
        uni.setStorageSync("devices", devices.filter(x => !(x && x.dev === d.dev && x.host === d.host)));
      }
    } catch (e) {}
  }
  ["shareOn", "shareOnDev", "bleToken", "bleAuto", "bleAutoDeviceId", "fwVersion", "fwVersionDev"].forEach((k) => {
    try { uni.removeStorageSync(k); } catch (e) {}
  });
  if (oldId) {
    try { uni.closeBLEConnection({ deviceId: oldId, success() {}, fail() {} }); } catch (e) {}
  }
}

export function mqttIsConnected() {
  return !!client && connected;
}

export function mqttReconnectNow() {
  if (!client) return false;
  try {
    client.reconnect();
    return true;
  } catch (e) {
    return false;
  }
}

export function mqttDisconnect() {
  const old = client;
  // 先清引用再关闭，避免旧 client 的 close 回调误触发页面 onDisconnect/立即重连
  client = null;
  clientKey = "";
  connected = false;
  if (old) {
    try { old.end(true); } catch (e) {   }
  }
  Array.from(pendingAcks.entries()).forEach(([k, fn]) => {
    pendingAcks.delete(k);
    try { fn(0); } catch (e) {}
  });
}

export function publishCmd(params, payload, silent) {
  return new Promise((resolve) => {
    const c = client;
    if (!c || !connected || clientKey !== devKeyOf(params)) {
      if (!silent) console.warn("[MQTT] publish while disconnected");
      resolve(false);
      return;
    }
    const msg = Object.assign(
      { role: params.isShare ? "share" : "main", owner: params.ownerToken || "" },
      payload,
      { id: "c" + Date.now() + "_" + (++seq) }
    );
    let done = false;
    const finish = (ok) => {
      if (done) return;
      done = true;
      clearTimeout(tm);
      resolve(ok);
    };
    const tm = setTimeout(() => finish(false), 2000);
    try {
      c.publish(topicOf(params, "cmd"), JSON.stringify(msg), { qos: 1, retain: false }, (err) => finish(!err));
    } catch (e) {
      finish(false);
    }
  });
}

export function publishCmdAck(params, payload, timeoutMs) {
  return new Promise((resolve) => {
    const c = client;
    if (!c || !connected || clientKey !== devKeyOf(params)) {
      resolve({ ok: false, code: 0, offline: true });
      return;
    }
    const id = "c" + Date.now() + "_" + (++seq);
    const msg = Object.assign(
      { role: params.isShare ? "share" : "main", owner: params.ownerToken || "" },
      payload,
      { id }
    );
    let done = false;
    const finish = (res) => {
      if (done) return;
      done = true;
      clearTimeout(timer);
      pendingAcks.delete(id);
      resolve(res);
    };
    const timer = setTimeout(() => finish({ ok: false, code: 0, timeout: true }), timeoutMs || 5000);
    pendingAcks.set(id, (code) => {
      if (code === 0) finish({ ok: false, code: 0, offline: !connected });
      else finish({ ok: code === 200, code });
    });
    try {
      c.publish(topicOf(params, "cmd"), JSON.stringify(msg), { qos: 1, retain: false }, (err) => {
        if (err) finish({ ok: false, code: 0, error: String((err && err.message) || err) });
      });
    } catch (e) {
      finish({ ok: false, code: 0, error: String(e) });
    }
  });
}

function tempSession(params, payload, waitMs) {
  return new Promise((resolve) => {
    const result = { authOk: false, online: false, onlineKnown: false, ok: false, published: false, code: 0, reason: "" };
let finished = false;
    let tm = null;
    let grace = null;
    let c = null;
    let pendingId = "";
    const finish = () => {
      if (finished) return;
      finished = true;
      clearTimeout(tm);
      clearTimeout(grace);
      if (c) { try { c.end(true); } catch (e) {   } }
      resolve(result);
    };
    try {
      c = mqtt.connect(buildWssUrl(params), buildMqttOptions({
        clientId: "app_" + params.dev + "_t" + Math.random().toString(36).slice(2, 7),
        username: params.appUser,
        password: params.appPass || "",
        clean: true,
        keepalive: 60,
        reconnectPeriod: 0,
        connectTimeout: 8000,
        protocolVersion: 4
      }));
    } catch (e) {
      result.reason = String(e);
      finish();
      return;
    }
    c.on("connect", () => {
      result.authOk = true;
      c.subscribe([topicOf(params, "online"), topicOf(params, "ack")], { qos: 1 }, () => {
        grace = setTimeout(() => {
          if (payload && result.online) {
            pendingId = "t" + Date.now();
            const msg = Object.assign(
              { role: params.isShare ? "share" : "main", owner: params.ownerToken || "" },
              payload,
              { id: pendingId }
            );
            c.publish(topicOf(params, "cmd"), JSON.stringify(msg), { qos: 1, retain: false }, (err) => {
              result.published = !err;
              if (finished) return;
              if (err) {
                result.ok = false;
                result.reason = "发布失败";
                finish();
                return;
              }
              result.ok = true;

              setTimeout(finish, 2500);
            });
          } else {
            result.ok = false;
            finish();
          }
        }, waitMs || 900);
      });
    });
    c.on("message", (topic, p) => {
      if (topic === topicOf(params, "online")) {
        result.onlineKnown = true;
        result.online = p.toString() === "1";
      } else if (topic === topicOf(params, "ack")) {
        const obj = parseJson(p ? p.toString() : "");
        if (obj && pendingId && obj.id === pendingId && obj.code !== undefined) {
          result.code = Number(obj.code) || 0;
          if (result.code === 200) {
            result.ok = true;
            finish();
          } else {
            result.ok = false;
            result.reason = result.code === 400 ? "指令被拒绝（账号权限或参数无效）" : result.code === 403 ? "设备拒绝：绑定归属校验失败，请重新扫码" : ("设备返回错误 code=" + result.code);
            finish();
          }
        }
      }
    });
    c.on("error", (e) => {
      if (!result.authOk) {
        result.reason = String((e && (e.message || e)) || "connect error");
        finish();
      }
    });
    c.on("close", () => {
      if (!result.authOk) {
        if (!result.reason) result.reason = "连接被拒绝(账号或密码不对)";
        finish();
      } else if (!finished) {
        result.ok = false;
        if (!result.reason) result.reason = "连接已断开";
        finish();
      }
    });
    tm = setTimeout(finish, 10000);
  });
}

export function probeAppLogin(params) {
  return tempSession(params, null, 900);
}

export function sendCmdTemp(params, payload) {
  return tempSession(params, payload, 900);
}

const B64C = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
export function b64Encode(bytes) {
  let out = "";
  for (let i = 0; i < bytes.length; i += 3) {
    const a = bytes[i], b = bytes[i + 1], c = bytes[i + 2];
    out += B64C[a >> 2];
    out += B64C[((a & 3) << 4) | ((b || 0) >> 4)];
    out += b === undefined ? "=" : B64C[((b & 15) << 2) | ((c || 0) >> 6)];
    out += c === undefined ? "=" : B64C[c & 63];
  }
  return out;
}
export function b64Decode(str) {
  const s = String(str).replace(/[^A-Za-z0-9+/=]/g, "");
  const bytes = [];
  for (let i = 0; i < s.length; i += 4) {
    const e1 = B64C.indexOf(s[i]), e2 = B64C.indexOf(s[i + 1]);
    const e3 = B64C.indexOf(s[i + 2]), e4 = B64C.indexOf(s[i + 3]);
    bytes.push((e1 << 2) | (e2 >> 4));
    if (s[i + 2] !== "=" && e3 >= 0) bytes.push(((e2 & 15) << 4) | (e3 >> 2));
    if (s[i + 3] !== "=" && e4 >= 0) bytes.push(((e3 & 3) << 6) | e4);
  }
  return bytes;
}