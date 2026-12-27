# HMD Global Nokia 3.2 (`nokia-deadpool` / `DPL_sprout`)

> **Work in progress.** Do not flash as a daily driver. As of 2026-12-27,
> lk2nd v4 boots on slot `_a` and chainloads the Cheip OS kernel into the
> Cheip OS `0.6.46` rootfs on `userdata`; the full Cheip UI boots with
> working display and touch. lk2nd v4 marks the active A/B slot successful
> before booting Linux, so the stock bootloader no longer falls back to
> crDroid on slot `_b` after the retry budget expires. Flashing the rootfs
> erased crDroid's user data on slot `_b`; crDroid's `boot_b` and `dtbo_b`
> are untouched.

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
| Console / bootdevice | `ttyMSM0,115200` (`0x78B0000`), `7824900.sdhci` |
| Partition layout | A/B, page size `2048`, stock Android boot header v1 |

## Verified bring-up (2026-12-26)

- **lk2nd v3** built by `.github/workflows/build-lk2nd-deadpool.yml`
  (`LK2ND_QCDTBS=""`, 31 `ADTBS`, `lk2nd.img` 333,840 bytes) answers
  `getvar product` with `lk2nd-msm8952`, `lk2nd:version` with
  `23.1-next-de1b35f4-20261218-dirty`, `lk2nd:model` with
  `HMD Global Nokia 3.2 (deadpool)`, `lk2nd:compatible` with
  `nokia,deadpool` and `lk2nd:panel` with
  `qcom,mdss_dsi_st7703_720p_ski_video`.
- A RAM boot of the stock `SDM429 MTP` DTB with a diagnostic `/lk2nd` node
  added produced the lk2nd log:
  `Active Slot: (_b)`, `Detected device: HMD Global Nokia 3.2 (deadpool)
  (compatible: nokia,deadpool)`, `MDP continuous splash detected: pipe RGB_0,
  base: 0x90001000, stride: 2160, src: 720x1520`, and a virtual `lk2nd`
  partition of `512 KiB` split from `boot`.
- **Persistent slot `_a` boot:** `boot_a` holds a combined image: the first
  512 KiB are `lk2nd.img` (v3) followed by zero padding to 512 KiB, then
  `nokia-deadpool-boot.img` at `boot_a + 512 KiB`. `dtbo_a` holds the minimal
  QRD 3 overlay (`qcom,board-id = <0xb 3>`, empty `__fixups__`). With slot
  `_a` active, the stock bootloader starts lk2nd, lk2nd reads the boot image
  from its virtual `boot` partition and boots the mainline kernel.
- **Cheip kernel:** the `Port images` runs `51914136079` and `51970200720`
  (release `ports`, version `0.6.46`) built `nokia-deadpool-boot.img` with
  Linux `7.2.8-msm89x7` (gzip kernel + appended 53,996-byte DTB,
  `sdm429-nokia-deadpool.dts`). It first booted to the postmarketOS
  initramfs debug shell on the 720x1520 display, and now boots the full
  Cheip UI from the rootfs below.
- **Touch:** HMD's Nokia 3.2 kernel source identifies the controller as a
  FocalTech FT5446 (`T89626_DJ0x67_FT5446Q03_720x1520` firmware). The
  first build left `CONFIG_TOUCHSCREEN_EDT_FT5X06=m`, and no touch module
  was present in the initramfs, so no driver loaded. Run `51970200720`
  rebuilt the kernel with `CONFIG_TOUCHSCREEN_EDT_FT5X06=y`
  (`nokia-deadpool-boot.img` SHA256
  `985177181e54e934955c96e84b1a4c5c8d533c22e450df409af31525ef21dcfb`);
  the driver probes the controller at `0x38` on `blsp1_i2c3` through its
  generic FocalTech path, and tapping/dragging on the debug shell and
  on-screen keyboard now works.
- **Cheip OS rootfs:** release `ports` `0.6.46`, `nokia-deadpool.img.xz`
  (347,853,912 bytes, SHA256
  `b382c28c46fce7d0d260cc20f00a20744edd3b7d8c2d19ef440a161f77b2ec80`,
  decompressed raw image 2,114,977,792 bytes) was verified against the
  release manifest chunks and flashed to `userdata` from stock `Deadpool`
  fastboot with `fastboot -S 256M flash userdata nokia-deadpool.img`
  (5 sparse chunks, all OK). With slot `_a` active the phone boots the
  full Cheip OS UI. This erased crDroid's user data.
- **A/B slot fallback fixed (lk2nd v4):** stock ABL marks slot `_a`
  unbootable (`slot-unbootable:a: Yes`, `slot-retry-count:a: 0`) after the
  retry budget expires because Cheip OS never marks the slot successful,
  and then falls back to crDroid on slot `_b`. The patch
  `devices/nokia-deadpool/lk/0001-lk2nd-mark-active-slot-successful.patch`
  adds `partition_mark_slot_successful()` to
  `platform/msm_shared/ab_partition_parser.c` and calls it from
  `app/aboot/aboot.c` before `boot_linux_from_mmc()`, setting the GPT
  success bit, priority and max retry count, clearing the unbootable bit
  and persisting the GPT with `attributes_update()`. lk2nd v4 was built
  locally (`lk2nd.img` 333,840 bytes, SHA256
  `6456833c9be4ee6a1ab30a7bd6dce44c45c0b705ce47b5307d90c5a8f7da26bf`,
  `partition_mark_slot_successful` present in `lk.sym`). Combined slot-a
  image `nokia-deadpool-boot_a-lk2nd-v4.img` (23,431,168 bytes, SHA256
  `8c1688b7d7cd98ad018f38c3301066ff7a169e785d4e5b93d58b7900b2c273bb`)
  was flashed only to `boot_a`, slot `a` set active, and the full Cheip OS
  UI booted again on slot `_a`.
- **crDroid 13 on slot `_b`:** `boot_b` and `dtbo_b` were never modified
  and are stock/crDroid; `slot-unbootable:b` is `No`. Its `userdata` was
  erased by the Cheip rootfs flash.

## Slot layout and switching

```sh
# From Android: enter the stock bootloader
adb reboot bootloader
# Or with the phone off: hold Volume Down and press Power.

fastboot getvar product          # "Deadpool" = stock bootloader
fastboot getvar current-slot

# Boot Cheip OS from slot _a (stored, not needed for every test)
fastboot set_active a
fastboot reboot                 # lk2nd -> Cheip kernel -> Cheip UI

# Back to crDroid 13 on slot _b
# With slot _a active: hold Volume Down + Power at power-on -> stock fastboot
fastboot set_active b
fastboot reboot
```

The combined slot-a image is built locally from the v4 artifacts: append
`lk2nd.img` padded with zeros to 524,288 bytes followed by
`nokia-deadpool-boot.img`, flash it with `fastboot flash boot_a <image>`
from stock fastboot, then `fastboot set_active a`. Never write it to
`boot_b`.

Known quirk: `fastboot getvar all` in lk2nd fastboot wedged the USB link on
Windows; query individual variables instead.

## Reference trees

- Kernel base: `yarons/linux_msm89x7` (`gtowifi/android-7.2.8-r21`), same
  SDM429 7.2.8 base used by `devices/samsung-gtowifi`.
- Closest Nokia sibling DTS in that kernel:
  `arch/arm64/boot/dts/qcom/sdm439-nokia-panther.dts` (Nokia 4.2, same
  PM8953 + PMI632 pair and 720x1520 size).
- Panel driver already in tree:
  `drivers/gpu/drm/panel/panel-sitronix-st7703.c`.
- Stock kernel source: `HMD-OSS-Archive/android_kernel_nokia_3.2`
  (`hmd/Nokia_3.2`) identifies the touch controller as FocalTech FT5446
  and has the stock `focaltech,fts` DT node.
- Board DTS: `kernel/0001-arm64-dts-qcom-add-nokia-deadpool.patch`
  (`sdm429-nokia-deadpool.dts`).

## Remaining work

1. Verify the display path through the mainline ST7703/MDP5 drivers (the
   UI is visible on the simple-framebuffer path; backlight, rotation and
   GPU rendering untested).
2. Bring up and test USB gadget/host, charging and battery, Wi-Fi,
   Bluetooth, audio, modem, sensors, camera, keys, SD card and suspend.
