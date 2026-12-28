# HMD Global Nokia 3.2 (`nokia-deadpool` / `DPL_sprout`)

> **Work in progress.** Do not flash as a daily driver. As of 2026-12-28,
> lk2nd v4 boots on slot `_a` and chainloads the Cheip OS kernel into the
> Cheip OS `0.6.46` rootfs on `userdata`. Boot, display (`simpledrm`),
> touch, Wi-Fi, Bluetooth, Adreno 504 GPU render (`FD505` on
> `/dev/dri/renderD128`), and the white power-button status LED are verified
> live. Flashing the rootfs erased crDroid's user data on slot `_b`;
> crDroid's `boot_b` and `dtbo_b` are untouched.

## Verified hardware info (read directly from the phone & backup)

| Property | Value |
| --- | --- |
| Codename | `deadpool` / `DPL_sprout` |
| Board ID string | `T89626EA3` (Wingtech ODM) |
| SoC | Qualcomm Snapdragon 429 (`SDM429`, 4x Cortex-A53, Adreno 504) |
| `qcom,msm-id` | `<0x162 0>` (`QCOM_ID_SDM429 0`) |
| `qcom,board-id` (active `DTBO[23]`) | `<0xb 3>` (`QCOM_BOARD_ID_QRD 3`) |
| `qcom,pmic-id` | `<0x10016 0x25 0 0>` |
| Screen | 720x1520, 6.26" IPS LCD (`qcom,mdss_dsi_st7703_720p_ski_video`) |
| Touch | FocalTech FT5446 (`blsp1_i2c3` @ `0x38`, irq `gpio65`, rst `gpio64`) |
| Power-button LED | `white:status` (`pmi632_lpg` reg `<1>`) |
| Wi-Fi / BT | WCNSS `CNSS-PR-4-0-3` (`qcom,wcn3660b`, 2.4 + 5 GHz) |
| Ambient light sensor | AMS `TSL2540` (per `persist/sensors/sns.reg`; no driver in tree) |
| Rear camera (13 MP) | `s5k3l6` or `hi1336` (per `vendor_b/etc/camera/camera_config.xml`; not in tree) |
| Front camera (5 MP) | `hi556` (driver in tree) or `gc5025h` (not in tree) |
| Console / bootdevice | `ttyMSM0,115200` (`0x78B0000`), `7824900.sdhci` |
| Partition layout | A/B, page size `2048`, stock Android boot header v1 |

## Verified live status (2026-12-28)

- **lk2nd v4 & A/B slot persistence:**
  `devices/nokia-deadpool/lk/0001-lk2nd-mark-active-slot-successful.patch`
  calls `partition_mark_slot_successful()` before `boot_linux_from_mmc()`,
  keeping `slot-retry-count:a: 7` and `slot-unbootable:a: No`.
- **Current flashed `boot_a`:**
  `nokia-deadpool-boot_a-lk2nd-v4-gpu.img` (23,431,168 B, SHA256
  `e616d09492f1b5b1317f60a6ad76a665aef7747f06bc6cc9d33dc784194abac1`),
  combining `lk2nd v4` (padded to 512 KiB) + Linux `7.2.8-msm89x7`
  (`CONFIG_TOUCHSCREEN_EDT_FT5X06=y`) with `gpu@1c00000` enabled
  (`blsp1_i2c4` kept disabled).
- **Read-only stock firmware loader:**
  `/usr/libexec/nokia-deadpool-firmware` (run at boot via OpenRC and
  `/etc/local.d/nokia-deadpool-firmware.start`) mounts `modem_b` (vfat),
  `vendor_b` (ext4, `ro,noload`), and `persist` (ext4, `ro,noload`)
  strictly read-only into `/run/nokia-deadpool-firmware/target`, sets
  `firmware_class.path`, starts `a204000.remoteproc` (`wcnss.mdt`), and
  loads `wcn36xx`, `btqcomsmd`, and `msm` (`separate_gpu_kms=1`).
- **Wi-Fi:** `wlan0` auto-starts on boot and connects (verified on 2.4/5 GHz).
- **Bluetooth:** `hci0` powered on under BlueZ 5.88 (`btqcomsmd`).
- **Adreno 504 GPU:** up on `/dev/dri/card1` + `/dev/dri/renderD128`
  (`freedreno FD505`, OpenGL ES 3.1 Mesa 26.3.3).
  > While `card0` is still `simpledrm`, `/etc/modprobe.d/nokia-deadpool-gpu.conf`
  > passes `options msm separate_gpu_kms=1` and `blacklist msm` so `msm` loads
  > once after firmware is mounted. Remove that override when moving to the
  > MDP5+ST7703 kernel below so `msm` owns both display and GPU on `card0`.
- **UI speed on `simpledrm`:** `cheip-shell` in this rootfs does not include
  `skia-opengl`, so falling back to FemtoVG on `card0` (`simpledrm`) runs
  169 MB Mesa `llvmpipe`. Switching `/var/lib/cheip/shell.env` to
  `SLINT_BACKEND=linuxkms-software` cut RAM usage from `250 MB` to `168 MB`
  and removed software-GL lag. `pkg/shell.env` automatically selects
  `linuxkms-femtovg` once `/dev/dri/renderD128` and
  `/sys/class/drm/card0-DSI-1` are both present.
- **Power-button white LED:** `/usr/libexec/nokia-deadpool-led` drives
  `/sys/class/leds/white:status` (`pmi632_lpg` reg `<1>`) and pulses 3x at
  boot via `/etc/local.d/nokia-deadpool-led.start`.
- **Touch:** FocalTech FT5446 probes cleanly through built-in
  `CONFIG_TOUCHSCREEN_EDT_FT5X06=y`.
- **crDroid on slot `_b`:** `boot_b` and `dtbo_b` were never modified.

## Known issues & findings

- **Enabling `blsp1_i2c4` (`0x78b8000`) bootloops** (tested in both
  `bringup` and `sensors-dtb` builds). It stays disabled in
  `0001-arm64-dts-qcom-add-nokia-deadpool.patch` until its ownership /
  pinctrl / regulator dependency is diagnosed.
- **Never `modprobe -r msm` live:** unloading `msm` after GPU bind
  segfaults in `adreno_remove+0x18/0x70`.
- **Ambient light sensor:** `persist/sensors/sns.reg` identifies `TSL2540`
  (AMS), which has no driver in `linux_msm89x7/drivers/iio/light/`.
- **Cameras:** `vendor_b/etc/camera/camera_config.xml` lists `s5k3l6` /
  `hi1336` (rear) and `hi556` / `gc5025h` (front). Only `hi556` has a
  driver in `linux_msm89x7` (`CONFIG_VIDEO_HI556=m`); `libcamera` is not
  yet installed in the rootfs.
- **`fastboot getvar all`** in lk2nd fastboot wedged the USB link on
  Windows; query individual variables instead.

## Pending kernel rebuild (MDP5 + ST7703 + backlight + `hi556`)

Prepared locally for the next `Port images` workflow build:
- `kernel/0001-arm64-dts-qcom-add-nokia-deadpool.patch`: adds `&mdss`,
  `&mdss_dsi0`, `&mdss_dsi0_out`, `&mdss_dsi0_phy`, `panel@0`
  (`nokia,deadpool-st7703-ski`), `backlight` (`pwm-backlight` on
  `pm8953_pwm` + `pm8953_gpios 8` `DTEST2` + `pm8953_l5`), `&gpu`,
  `&wcnss_iris`, `&mpss_mem`, and `&pmi632_lpg led@1` (keeps `blsp1_i2c4`
  disabled).
- `kernel/0002-drm-panel-st7703-add-nokia-deadpool-ski.patch`: adds
  `nokia,deadpool-st7703-ski` to upstream `panel-sitronix-st7703.c` with
  the 23 init commands dumped verbatim from the Nokia 3.2 panel.
- `kernel/config-additions`: enables `CONFIG_DRM_PANEL_SITRONIX_ST7703=y`
  and `CONFIG_VIDEO_HI556=m`.

## Slot layout and switching

```sh
# From Android: enter the stock bootloader
adb reboot bootloader
# Or with the phone off: hold Volume Down and press Power.

fastboot getvar product          # "Deadpool" = stock bootloader
fastboot getvar current-slot

# Boot Cheip OS from slot _a
fastboot set_active a
fastboot reboot                 # lk2nd -> Cheip kernel -> Cheip UI

# Back to crDroid on slot _b
# With slot _a active: hold Volume Down + Power at power-on -> stock fastboot
fastboot set_active b
fastboot reboot
```

Combined `boot_a` layout: `lk2nd.img` (v4) zero-padded to 524,288 bytes,
followed by `nokia-deadpool-boot.img`. Flash only to `boot_a` (never
`boot_b`), then `fastboot set_active a`.

## Reference trees

- Kernel base: `yarons/linux_msm89x7` (`gtowifi/android-7.2.8-r21`), same
  SDM429 7.2.8 base used by `devices/samsung-gtowifi`.
- Closest Nokia sibling DTS:
  `arch/arm64/boot/dts/qcom/sdm439-nokia-panther.dts` (Nokia 4.2).
- Panel driver: `drivers/gpu/drm/panel/panel-sitronix-st7703.c`.
- Stock kernel source: `HMD-OSS-Archive/android_kernel_nokia_3.2`
  (`hmd/Nokia_3.2`).

## Remaining work

1. Rebuild `linux-nokia-deadpool` with MDP5 + ST7703 + PWM backlight +
   `CONFIG_VIDEO_HI556=m`, remove `separate_gpu_kms=1` / `blacklist msm`,
   and verify 60 fps `FD505` rendering on `card0-DSI-1` + backlight slider.
2. Diagnose why `blsp1_i2c4` bootloops and add a `TSL2540` driver or
   alternative for auto-brightness; wire accelerometer for auto-rotate.
3. Add `&camss` / `&cci` / `&cci_i2c1` DT node for front camera `hi556`
   and install `libcamera`.
4. Bring up audio, modem, battery/charging, USB gadget/host, SD card, and
   suspend.
