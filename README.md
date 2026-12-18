# HyperOS 3 Hey Google Qualcomm DSP Fix (`hotword_hexagon_privapp`)

[中文说明](#中文说明) | [English](#english)

Repository: https://github.com/AkinaHaruka/hyperos3_heygoogle_qualcomm_dsp_fix  
Author: **秋奈 (AkinaHaruka)**

---

## 中文说明

### ⚠️ 兼容性与前置要求（必看）

1. **必须配合 xApps 模块使用**
   - 本模块仅负责挂载并启用适配后的热词注册包（不包含 `privapp-permissions` XML、语音权限配置或音频配置修补），必须与 **xApps**（XGoogle）模块配合使用。
2. **仅适用于 Android 15（SDK 35）**
   - **Android 14 及以下**：**不适用**（旧版固件/ADSP 语音模型格式与 TFL3 WIDEBAND 不匹配）。
   - **Android 15（如 HyperOS 3 / SDK 35）**：**适用**（本模块的核心适用范围）。
   - **Android 16（SDK 36）及以上**：**不需要本模块**（xApps 模块本身已会在 SDK ≥ 36 时自动安装 WIDEBAND 热词注册包）。

---

### 修复原理

在部分高通平台（例如已实测的 **SM8475 / Snapdragon 8+ Gen 1**，Redmi K50 Ultra / `diting`，HyperOS 3 / Android 15）上：

- 系统底层 ADSP 固件（`adsp.b23`）实际运行的是 **Google TFL3** 引擎（`892cd3c8-f513-35c4-8397-b5d21fccb491`）。
- 若使用常见的 Android 13 `HotwordEnrollment*HEXAGON.apk`（旧版 43,904 字节 `.mmap` 模型），`START_RECOGNITION` 后约 20–30 ms 会直接触发 `3000000.remoteproc-adsp` 致命异常并陷入持续 SSR 重启循环。
- xApps 内置的新版 WIDEBAND 包（含 `wb_small_universal.tflite` / `y_google_small_universal.tflite` 等 TFL3 模型）原版要求 `minSdkVersion=36`（Android 16），导致在 Android 15 设备上被跳过。
- 本模块将 xApps 中的 WIDEBAND（TFL3）热词注册包修改为 `minSdkVersion=34`、`targetSdkVersion=35`（4 字节资源对齐并使用 APK v2 重签名），分别替换：
  - `HotwordEnrollmentXGoogleHEXAGON.apk`
  - `HotwordEnrollmentOKGoogleHEXAGON.apk`（对应 `YGoogleHEXAGON_WIDEBAND`）
  并在开机后通过 `service.sh` 确保两个包处于启用状态，从而在 **Android 15** 上启用真正的 **`trusted_hotword_dsp`（ADSP 熄屏硬件语音唤醒）**。

---

### 安装与使用

1. 确保已安装并启用 **xApps** 模块（提供 `privapp-permissions`、`com.android.hotwordenrollment.common.util` 依赖及相关音频/Google 服务配置）。
2. 将本仓库打包为 ZIP，通过 KernelSU / Magisk 刷入并重启。
3. 若此前挂载过旧版 `.mmap` 模型导致模型数据库残留，建议在 Google 应用设置中**关闭并重新开启 / 重新训练一次 Voice Match**（或强行停止一次 Google 应用让其重新下发新版 TFL3 模型）。

---

### 验证是否生效（ADB）

```bash
# 1. 确认已切换为硬件 DSP 检测器及新版模型版本号（如 750458448）
adb shell su -c "dumpsys voiceinteraction | grep -E 'DetectorType|model_version|keyphrase_id'"
# 期望输出包含: DetectorType=trusted_hotword_dsp

# 2. 确认 Qualcomm SoundTrigger Module 0 已加载并处于 ACTIVE（如 dataSize: 53092）
adb shell su -c "dumpsys soundtrigger_middleware | tail -n 30"

# 3. 确认亮屏/熄屏后 ADSP 无异常重启崩溃
adb shell su -c "dmesg | grep -E 'handling crash|fatal error'"
# 期望无输出
```

---

## English

### ⚠️ Compatibility & Requirements

1. **Requires xApps**
   - This module **must be used together with the xApps (XGoogle) module**. It only mounts and enables the patched enrollment APKs and intentionally does **not** ship `privapp-permissions` XML or audio XML patches—those are provided by xApps.
2. **Android 15 (SDK 35) ONLY**
   - **Android 14 and below**: **Not supported** (incompatible sound model format; legacy `.mmap` vs. TFL3 WIDEBAND).
   - **Android 15 (SDK 35, e.g., HyperOS 3)**: **Supported** (target version of this fix).
   - **Android 16 (SDK 36) and above**: **Not needed** (xApps natively installs the WIDEBAND APKs on SDK ≥ 36).

---

### Background & How It Works

On Snapdragon platforms such as **SM8475 (Snapdragon 8+ Gen 1)** running Android 15 (e.g., Redmi K50 Ultra / `diting` on HyperOS 3):

- The Qualcomm ADSP firmware (`adsp.b23`) runs the **TFL3** hotword engine (`892cd3c8-f513-35c4-8397-b5d21fccb491`).
- Legacy Android 13 `HotwordEnrollment*HEXAGON.apk` packages enroll an older 43,904-byte `.mmap` sound model, causing an immediate `3000000.remoteproc-adsp` fatal crash (~20–30 ms after `START_RECOGNITION`) and an endless ADSP SSR reboot loop.
- The WIDEBAND TFL3 APKs bundled inside xApps (`wb_small_universal.tflite` / `y_google_small_universal.tflite`) declare `minSdkVersion=36` / `targetSdkVersion=36` (Android 16), so xApps skips installing them on Android 15.
- This module takes those WIDEBAND TFL3 APKs, patches `AndroidManifest.xml` to `minSdkVersion=34` and `targetSdkVersion=35`, 4-byte aligns uncompressed ZIP entries (`resources.arsc`), applies an APK Signature Scheme v2 signature, mounts them into both `/product/priv-app` and `/system/product/priv-app`, and enables both enrollment packages at boot via `service.sh`.

---

### Installation

1. Install and enable the **xApps** module first.
2. Zip the contents of this repository and flash it in **KernelSU** or **Magisk**, then reboot.
3. If you previously enrolled a legacy `.mmap` model, toggle **Voice Match** off and back on (or retrain your voice model / force-stop the Google App once) so Google App re-enrolls the TFL3 model.

---

### Verification (ADB)

```bash
# 1. Confirm hardware DSP detector is active
adb shell su -c "dumpsys voiceinteraction | grep -E 'DetectorType|model_version|keyphrase_id'"
# Expected: DetectorType=trusted_hotword_dsp

# 2. Confirm Qualcomm STHAL Module 0 has an ACTIVE PhraseSoundModel (e.g. dataSize: 53092)
adb shell su -c "dumpsys soundtrigger_middleware | tail -n 30"

# 3. Confirm zero ADSP crashes while screen-on and screen-off (LPI)
adb shell su -c "dmesg | grep -E 'handling crash|fatal error'"
# Expected: empty output
```
