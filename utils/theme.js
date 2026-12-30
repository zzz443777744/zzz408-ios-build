export const THEMES = [
  {
    id: "obsidian",
    name: "黑",

    swatches: ["#0b1322", "#1a2b44", "#4f8cff"],
    vars: {
      "--bg-grad": "radial-gradient(ellipse 135% 35% at 50% 36%, rgba(188, 203, 222, 0.36) 0%, rgba(112, 132, 160, 0.24) 30%, rgba(35, 50, 76, 0.10) 56%, rgba(8, 12, 20, 0) 78%), linear-gradient(180deg, #0b1220 0%, #0f1b30 18%, #14243d 31%, #1a2b44 38%, #0d1626 52%, #070b13 68%, #05070c 100%)",
      "--bg-solid": "#070b13",
      "--card": "#141b27",
      "--card-line": "rgba(255, 255, 255, 0.09)",
      "--hero-grad": "linear-gradient(180deg, rgba(5, 8, 14, 0) 0%, rgba(5, 8, 14, 0.12) 100%)",
      "--accent": "#4f8cff",
      "--accent-rgb": "79, 140, 255",
      "--accent2": "#8ea4c4",
      "--accent2-rgb": "142, 164, 196",
      "--ok": "#35d07f",
      "--ok-rgb": "53, 208, 127",
      "--warn": "#ff6b6b",
      "--warn-rgb": "255, 107, 107",
      "--amber": "#f2aa4a",
      "--amber-rgb": "242, 170, 74",
      "--car-rgb": "126, 154, 194",
      "--text": "#f4f7fb",
      "--text-soft": "rgba(226, 232, 240, 0.88)",
      "--text-muted": "rgba(178, 190, 206, 0.70)",
      "--text-dim": "rgba(148, 162, 180, 0.46)",
      "--line": "rgba(255, 255, 255, 0.08)",
      "--line-weak": "rgba(255, 255, 255, 0.055)",
      "--line-strong": "rgba(255, 255, 255, 0.15)",
      "--glass": "rgba(255, 255, 255, 0.06)",
      "--glass-weak": "rgba(255, 255, 255, 0.04)",
      "--glass-strong": "rgba(255, 255, 255, 0.11)",
      "--glass-hi": "rgba(255, 255, 255, 0.09)",
      "--glass-grad": "linear-gradient(160deg, rgba(255, 255, 255, 0.075) 0%, rgba(255, 255, 255, 0.02) 100%)",
      "--chip-bg": "rgba(15, 21, 32, 0.62)",
      "--mask": "rgba(4, 7, 13, 0.72)",
      "--pill-off": "#3a4352",
      "--knob": "#f1f5fa",
      "--ring-line": "rgba(255, 255, 255, 0.12)",
      "--car-shadow": "drop-shadow(0 30rpx 46rpx rgba(0, 0, 0, 0.68))"
    }
  },
  {
    id: "graphite",
    name: "灰",
    swatches: ["#0f1216", "#2a3038", "#b8c4d4"],
    vars: {
      "--bg-grad": "repeating-linear-gradient(135deg, rgba(255, 255, 255, 0.018) 0 2rpx, transparent 2rpx 10rpx), linear-gradient(160deg, #343b45 0%, #1e242c 42%, #0f1216 100%)",
      "--bg-solid": "#12161b",
      "--card": "#252c35",
      "--card-line": "rgba(255, 255, 255, 0.14)",
      "--hero-grad": "linear-gradient(150deg, rgba(184, 196, 212, 0.18) 0%, rgba(111, 143, 168, 0.08) 55%, rgba(18, 22, 27, 0.40) 100%)",
      "--accent": "#b8c4d4",
      "--accent-rgb": "184, 196, 212",
      "--accent2": "#6f8fa8",
      "--accent2-rgb": "111, 143, 168",
      "--ok": "#5be38b",
      "--ok-rgb": "91, 227, 139",
      "--warn": "#ff7b7b",
      "--warn-rgb": "255, 123, 123",
      "--amber": "#ffc45c",
      "--amber-rgb": "255, 196, 92",
      "--car-rgb": "184, 196, 212"
    }
  },
  {
    id: "ember",
    name: "黄",
    light: true,
    swatches: ["#eef0f3", "#ffffff", "#e9ff00"],
    vars: {
      "--bg-grad": "linear-gradient(180deg, #f7f8fa 0%, #f1f2f5 48%, #e9ebef 100%)",
      "--bg-solid": "#f3f4f6",
      "--card": "#ffffff",
      "--card-line": "rgba(20, 22, 26, 0.06)",
      "--hero-grad": "linear-gradient(180deg, rgba(255, 255, 255, 0) 0%, rgba(255, 255, 255, 0) 100%)",
      "--accent": "#e9ff00",
      "--accent-rgb": "233, 255, 0",
      "--accent2": "#1b1d21",
      "--accent2-rgb": "27, 29, 33",
      "--ok": "#22c55e",
      "--ok-rgb": "34, 197, 94",
      "--warn": "#ef4444",
      "--warn-rgb": "239, 68, 68",
      "--amber": "#f59e0b",
      "--amber-rgb": "245, 158, 11",
      "--car-rgb": "236, 238, 242",
      "--text": "#17181a",
      "--text-soft": "rgba(23, 24, 26, 0.84)",
      "--text-muted": "rgba(23, 24, 26, 0.52)",
      "--text-dim": "rgba(23, 24, 26, 0.34)",
      "--line": "rgba(20, 22, 26, 0.07)",
      "--line-weak": "rgba(20, 22, 26, 0.045)",
      "--line-strong": "rgba(20, 22, 26, 0.16)",
      "--glass": "#ffffff",
      "--glass-weak": "rgba(255, 255, 255, 0.72)",
      "--glass-strong": "#ffffff",
      "--glass-hi": "#ffffff",
      "--glass-grad": "linear-gradient(160deg, #ffffff 0%, #f8f9fb 100%)",
      "--chip-bg": "rgba(255, 255, 255, 0.84)",
      "--mask": "rgba(20, 22, 26, 0.34)",
      "--knob": "#ffffff",
      "--pill-off": "#d9dce2",
      "--ring-line": "rgba(20, 22, 26, 0.10)",
      "--icon-filter": "brightness(0)",
      "--icon-glow": "rgba(23, 24, 26, 0.35)",
      "--car-shadow": "drop-shadow(0 26rpx 42rpx rgba(24, 27, 34, 0.22))",
      "--on-accent": "#15170f"
    }
  },
  {
    id: "aurora",
    name: "青",
    swatches: ["#121314", "#1f2123", "#3ee8cb"],
    vars: {
      "--bg-grad": "linear-gradient(180deg, #18191b 0%, #131415 46%, #0d0e0f 100%)",
      "--bg-solid": "#121314",
      "--card": "#1d1f21",
      "--card-line": "rgba(255, 255, 255, 0.06)",
      "--hero-grad": "linear-gradient(180deg, rgba(10, 11, 12, 0) 0%, rgba(10, 11, 12, 0.16) 100%)",
      "--accent": "#3ee8cb",
      "--accent-rgb": "62, 232, 203",
      "--accent2": "#9aa3ab",
      "--accent2-rgb": "154, 163, 171",
      "--ok": "#3ddc84",
      "--ok-rgb": "61, 220, 132",
      "--warn": "#ff6b6b",
      "--warn-rgb": "255, 107, 107",
      "--amber": "#f2b45a",
      "--amber-rgb": "242, 180, 90",
      "--car-rgb": "26, 27, 29",
      "--text": "#f3f4f5",
      "--text-soft": "rgba(236, 238, 240, 0.90)",
      "--text-muted": "rgba(170, 176, 182, 0.72)",
      "--text-dim": "rgba(132, 139, 146, 0.48)",
      "--chip-bg": "rgba(24, 25, 27, 0.72)",
      "--line": "rgba(255, 255, 255, 0.06)",
      "--line-weak": "rgba(255, 255, 255, 0.045)",
      "--line-strong": "rgba(255, 255, 255, 0.12)",
      "--glass": "rgba(255, 255, 255, 0.055)",
      "--glass-weak": "rgba(255, 255, 255, 0.035)",
      "--glass-strong": "rgba(255, 255, 255, 0.10)",
      "--glass-hi": "rgba(255, 255, 255, 0.08)",
      "--glass-grad": "linear-gradient(180deg, #202224 0%, #1b1d1f 100%)",
      "--mask": "rgba(4, 5, 6, 0.74)",
      "--on-accent": "#07110f"
    }
  },
  {
    id: "snow",
    name: "白",
    swatches: ["#12151a", "#242830", "#d5dbe5"],
    vars: {
      "--bg-grad": "linear-gradient(165deg, #2b2f37 0%, #1a1d23 45%, #0a0c0f 100%)",
      "--bg-solid": "#12151a",
      "--card": "#242830",
      "--card-line": "rgba(255, 255, 255, 0.10)",
      "--hero-grad": "linear-gradient(160deg, rgba(213, 219, 229, 0.10) 0%, rgba(152, 163, 179, 0.05) 100%)",
      "--accent": "#d5dbe5",
      "--accent-rgb": "213, 219, 229",
      "--accent2": "#98a3b3",
      "--accent2-rgb": "152, 163, 179",
      "--ok": "#34d399",
      "--ok-rgb": "52, 211, 153",
      "--warn": "#f87171",
      "--warn-rgb": "248, 113, 113",
      "--amber": "#fbbf24",

      "--on-accent": "#14171c"
    }
  },
  {
    id: "violet",
    name: "一坨",

    light: true,
    swatches: ["#e9d8ff", "#fff5ff", "#8b3dff"],
    vars: {
      "--bg-grad": "radial-gradient(circle at 12% 6%, #fff6ff 0%, #f0ddff 32%, #dfc2ff 68%, #cba4ff 100%)",
      "--bg-solid": "#f5edff",
      "--card": "#ffffff",
      "--card-line": "rgba(124, 58, 237, 0.18)",
      "--hero-grad": "linear-gradient(152deg, #fff0ff 0%, #ead4ff 48%, #f7d6f6 100%)",
      "--accent": "#7c3aed",
      "--accent-rgb": "124, 58, 237",
      "--accent2": "#ff5fa2",
      "--accent2-rgb": "255, 95, 162",
      "--ok": "#16a34a",
      "--ok-rgb": "22, 163, 74",
      "--warn": "#e11d48",
      "--warn-rgb": "225, 29, 72",
      "--amber": "#f59e0b",
      "--amber-rgb": "245, 158, 11",
      "--car-rgb": "180, 120, 250",
      "--on-accent": "#ffffff",

      "--text": "#2a1a44",
      "--text-soft": "rgba(42, 26, 68, 0.82)",
      "--text-muted": "rgba(42, 26, 68, 0.58)",
      "--text-dim": "rgba(42, 26, 68, 0.42)",

      "--line": "rgba(255, 255, 255, 0.92)",
      "--line-weak": "rgba(255, 255, 255, 0.7)",
      "--line-strong": "rgba(124, 58, 237, 0.35)",
      "--glass-grad": "linear-gradient(160deg, rgba(255, 255, 255, 0.92) 0%, rgba(255, 255, 255, 0.66) 100%)",
      "--glass": "rgba(255, 255, 255, 0.7)",
      "--glass-weak": "rgba(255, 255, 255, 0.62)",
      "--glass-strong": "rgba(124, 58, 237, 0.12)",
      "--glass-hi": "rgba(124, 58, 237, 0.14)",
      "--chip-bg": "rgba(255, 255, 255, 0.78)",
      "--mask": "rgba(58, 36, 88, 0.42)",
      "--knob": "#ffffff",
      "--pill-off": "#b9a6d8",
      "--ring-line": "rgba(124, 58, 237, 0.22)",
      "--ring-inner": "radial-gradient(circle at 50% 40%, #ffffff, #e6d8fb)",
      "--icon-filter": "brightness(0)",
      "--icon-glow": "rgba(124, 58, 237, 0.45)",

      "--btn-radius": "36rpx",
      "--btn-radius-sm": "26rpx",
      "--card-shadow": "0 10rpx 28rpx rgba(91, 60, 120, 0.16)",
      "--car-shadow": "drop-shadow(0 26rpx 50rpx rgba(91, 60, 120, 0.26))",

      "--font-family": "\"MiSans Rounded\", \"HarmonyOS Sans Rounded\", \"OPPO Sans\", \"PingFang SC\", \"Helvetica Neue\", sans-serif",
      "--btn-line": "4rpx solid #ffffff",
      "--sticker-line": "4rpx solid #ffffff",
      "--card-radius": "28rpx",
      "--btn-shadow": "0 8rpx 0 rgba(91, 60, 120, 0.28), 0 16rpx 28rpx rgba(91, 60, 120, 0.16)",
      "--sticker-text": "0 1rpx 0 #ffffff, 1rpx 0 0 #ffffff, -1rpx 0 0 #ffffff, 0 -1rpx 0 #ffffff"
    }
  },
  {
    id: "cyber",
    name: "赛",
    swatches: ["#05060a", "#0d1220", "#3ecfb2"],
    vars: {
      "--bg-grad": "linear-gradient(165deg, #0b1020 0%, #05070d 50%, #010204 100%)",
      "--bg-solid": "#05060a",
      "--card": "#0d1220",
      "--card-line": "rgba(62, 207, 178, 0.10)",
      "--hero-grad": "linear-gradient(160deg, rgba(62, 207, 178, 0.10) 0%, rgba(201, 100, 163, 0.06) 100%)",
      "--accent": "#3ecfb2",
      "--accent-rgb": "62, 207, 178",
      "--accent2": "#c964a3",
      "--accent2-rgb": "201, 100, 163",
      "--ok": "#3ecfb2",
      "--ok-rgb": "62, 207, 178",
      "--warn": "#e8697d",
      "--warn-rgb": "232, 105, 125",
      "--amber": "#e3b95f",
      "--amber-rgb": "227, 185, 95",
      "--on-accent": "#03110f"
    }
  }
];

const CAR_FILTERS = {
  obsidian: "sepia(0.85) hue-rotate(178deg) saturate(1.45) brightness(0.82) contrast(1.06)",
  graphite: "sepia(0.6) hue-rotate(190deg) saturate(0.3) brightness(1.02)",
  ember: "grayscale(1) brightness(0.36) contrast(1.32)",
  aurora: "sepia(0.5) hue-rotate(148deg) saturate(1.05) brightness(0.96) contrast(1.03)",
  snow: "sepia(0.15) saturate(0.2) brightness(1.06)",
  violet: "sepia(0.65) hue-rotate(242deg) saturate(1.25) brightness(0.92) contrast(1.04)",
  cyber: "sepia(1) hue-rotate(120deg) saturate(2.1) brightness(0.9)"
};

const DARK_TOKENS = {
  "--text": "#ffffff",
  "--text-soft": "rgba(233, 237, 243, 0.9)",
  "--text-muted": "rgba(233, 237, 243, 0.6)",
  "--text-dim": "rgba(233, 237, 243, 0.4)",
  "--line": "rgba(255, 255, 255, 0.08)",
  "--line-weak": "rgba(255, 255, 255, 0.06)",
  "--line-strong": "rgba(255, 255, 255, 0.18)",
  "--glass-grad": "linear-gradient(160deg, rgba(255, 255, 255, 0.07) 0%, rgba(255, 255, 255, 0.02) 100%)",
  "--glass": "rgba(255, 255, 255, 0.06)",
  "--glass-weak": "rgba(255, 255, 255, 0.05)",
  "--glass-strong": "rgba(255, 255, 255, 0.12)",
  "--glass-hi": "rgba(255, 255, 255, 0.08)",
  "--chip-bg": "rgba(0, 0, 0, 0.36)",
  "--mask": "rgba(4, 7, 18, 0.68)",
  "--knob": "#e9edf3",
  "--pill-off": "#3d4655",
  "--ring-line": "rgba(255, 255, 255, 0.12)",
  "--ring-inner": "radial-gradient(circle at 50% 40%, rgba(255, 255, 255, 0.06), rgba(0, 0, 0, 0.4))",
  "--icon-filter": "brightness(0) invert(1)",
  "--icon-glow": "rgba(255, 255, 255, 0.6)",
  "--btn-radius": "22rpx",
  "--btn-radius-sm": "14rpx",
  "--card-shadow": "none",
  "--car-shadow": "drop-shadow(0 30rpx 60rpx rgba(0, 0, 0, 0.5))",
  "--font-family": "-apple-system, BlinkMacSystemFont, \"PingFang SC\", \"Helvetica Neue\", sans-serif",
  "--btn-line": "1rpx solid rgba(255, 255, 255, 0.08)",
  "--card-radius": "16rpx",
  "--btn-shadow": "none",
  "--sticker-text": "none"
};

const SHAPE_TOKENS = {
  obsidian: {
    "--card-radius": "32rpx",
    "--btn-radius": "30rpx",
    "--btn-radius-sm": "22rpx",
    "--pill-radius": "999rpx",
    "--btn-line": "1rpx solid rgba(255, 255, 255, 0.09)",
    "--btn-shadow": "0 10rpx 28rpx rgba(0, 0, 0, 0.28), inset 0 1rpx 0 rgba(255, 255, 255, 0.08)",
    "--card-shadow": "0 16rpx 40rpx rgba(0, 0, 0, 0.34)",
    "--accent-grad": "linear-gradient(135deg, #5b9bff, #2f6fe6)",
    "--on-accent": "#ffffff"
  },
  graphite: {
    "--card-radius": "10rpx",
    "--btn-radius": "8rpx",
    "--btn-radius-sm": "6rpx",
    "--pill-radius": "8rpx",
    "--btn-line": "1rpx solid rgba(255, 255, 255, 0.16)",
    "--btn-shadow": "inset 0 1rpx 0 rgba(255, 255, 255, 0.10), 0 3rpx 0 rgba(0, 0, 0, 0.35)",
    "--card-shadow": "0 10rpx 24rpx rgba(0, 0, 0, 0.35)",
    "--accent-grad": "linear-gradient(135deg, #d2dae4, #7d8e9f)",
    "--on-accent": "#0f141a"
  },
  ember: {
    "--card-radius": "40rpx",
    "--btn-radius": "999rpx",
    "--btn-radius-sm": "28rpx",
    "--pill-radius": "999rpx",
    "--btn-line": "none",
    "--btn-shadow": "0 10rpx 26rpx rgba(24, 27, 34, 0.08)",
    "--card-shadow": "0 16rpx 38rpx rgba(24, 27, 34, 0.09)",
    "--accent-grad": "linear-gradient(135deg, #f0ff4d, #d9f500)",
    "--on-accent": "#15170f",
    "--font-family": "-apple-system, BlinkMacSystemFont, \"SF Pro Display\", \"PingFang SC\", \"Helvetica Neue\", sans-serif"
  },
  aurora: {
    "--card-radius": "32rpx",
    "--btn-radius": "28rpx",
    "--btn-radius-sm": "20rpx",
    "--pill-radius": "999rpx",
    "--btn-line": "1rpx solid rgba(255, 255, 255, 0.06)",
    "--btn-shadow": "none",
    "--card-shadow": "none",
    "--accent-grad": "linear-gradient(135deg, #55f0d8, #2bc7ac)",
    "--on-accent": "#07110f"
  },
  snow: {
    "--card-radius": "22rpx",
    "--btn-radius": "16rpx",
    "--btn-radius-sm": "12rpx",
    "--pill-radius": "16rpx",
    "--btn-line": "1rpx solid rgba(255, 255, 255, 0.14)",
    "--accent-grad": "linear-gradient(135deg, #dbe1ea, #9aa5b4)",
    "--on-accent": "#11151a"
  },
  violet: {
    "--card-radius": "36rpx",
    "--btn-radius": "28rpx",
    "--btn-radius-sm": "20rpx",
    "--pill-radius": "999rpx",
    "--accent-grad": "linear-gradient(135deg, #7c3aed, #ff5fa2)",
    "--card-shadow": "0 12rpx 0 rgba(124, 58, 237, 0.16), 0 22rpx 40rpx rgba(124, 58, 237, 0.14)",
    "--btn-shadow": "0 8rpx 0 rgba(124, 58, 237, 0.25), 0 16rpx 28rpx rgba(124, 58, 237, 0.14)"
  },
  cyber: {
    "--card-radius": "0rpx",
    "--btn-radius": "0rpx",
    "--btn-radius-sm": "0rpx",
    "--pill-radius": "0rpx",
    "--btn-line": "1rpx solid rgba(62, 207, 178, 0.26)",
    "--btn-shadow": "0 0 12rpx rgba(62, 207, 178, 0.10)",
    "--accent-grad": "linear-gradient(135deg, #3ecfb2, #b2649a)",
    "--font-family": "\"Bahnschrift\", \"DIN Alternate\", \"PingFang SC\", sans-serif"
  }
};

THEMES.forEach((t) => {
  Object.keys(DARK_TOKENS).forEach((k) => {
    if (!t.vars[k]) t.vars[k] = DARK_TOKENS[k];
  });
  const shape = SHAPE_TOKENS[t.id];
  if (shape) Object.keys(shape).forEach((k) => { t.vars[k] = shape[k]; });
  if (!t.vars["--amber-rgb"]) t.vars["--amber-rgb"] = "251, 191, 36";
  if (!t.vars["--on-accent"]) t.vars["--on-accent"] = "#ffffff";
  t.vars["--car-filter"] = CAR_FILTERS[t.id] || "none";
});

export function getTheme(id) {
  return THEMES.find((t) => t.id === id) || THEMES[0];
}

export function themeStyle(id) {
  const t = getTheme(id);
  return Object.keys(t.vars)
    .map((k) => k + ":" + t.vars[k] + ";")
    .join("");
}

export function themeAccent(id) {
  return getTheme(id).vars["--accent"];
}

export function themeNavColor(id) {
  return getTheme(id).vars["--bg-solid"];
}

export function applyNavTheme(id) {
  if (uni.setNavigationBarColor) {
    const t = getTheme(id);
    uni.setNavigationBarColor({
      frontColor: t.light ? "#000000" : "#ffffff",
      backgroundColor: themeNavColor(id)
    });
  }
}
