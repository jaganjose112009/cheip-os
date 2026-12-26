# HMD Global Nokia 3.2 (`nokia-deadpool` / `DPL_sprout`)

> **Work in progress.** Do not flash as a daily driver. First milestone is
> booting `lk2nd` reliably on slot `_a` while keeping working `crDroid` safe on
> slot `_b`.

## Verified hardware info (read directly from the phone & backup)

| Property | Value |
| --- | --- |
| Codename | `deadpool` / `DPL_sprout` |
| Board ID string | `T89626EA3` (Wingtech ODM) |
| SoC | Qualcomm Snapdragon 429 (`SDM429`, 4× Cortex-A53, Adreno 504) |
| `qcom,msm-id` | `<0x162 0>` (`QCOM_ID_SDM429 0`) |
| `qcom,board-id` (active `DTBO[23]`) | `<0xb 3>` (`QCOM_BOARD_ID_QRD 3`) |
| `qcom,pmic-id` | `<0x10016 0x25 0 0>` |
| Screen | 720×1520, 6.26" IPS LCD (`qcom,mdss_dsi_st7703_720p_ski_video`) |
| Console / bootdevice | `ttyMSM0,115200` (`0x78B0000`), `7824900.sdhci` |
| Partition layout | A/B (active slot at backup: `_b`), boot header v1, page size `2048` |

## Reference trees
- Kernel base: `yarons/linux_msm89x7` (`gtowifi/android-7.2.8-r21`), same SDM429 7.2.8 base used by `devices/samsung-gtowifi`.
- Closest Nokia sibling DTS in that kernel: `arch/arm64/boot/dts/qcom/sdm439-nokia-panther.dts` (Nokia 4.2, same PM8953 + PMI632 pair and 720×1520 size).
- Panel driver already in tree: `drivers/gpu/drm/panel/panel-sitronix-st7703.c`.

## Remaining work before first Linux boot
1. Confirm `lk2nd` boots on `deadpool` (see updated `build-lk2nd-deadpool.yml` with `qcom,pmic-id` and `LK2ND_QCDTBS=""`).
2. Copy `devices/samsung-gtowifi/kernel/config-samsung-gtowifi.aarch64` to `kernel/config-nokia-deadpool.aarch64`.
3. Extract Nokia 3.2's exact touchscreen IC, button GPIOs, ST7703 panel init sequence, reserved-memory map, and Wi-Fi/regulator nodes from the phone/stock firmware (never commit vendor firmware blobs to git!).
4. Write `arch/arm64/boot/dts/qcom/sdm429-nokia-deadpool.dts` as `kernel/0001-arm64-dts-qcom-add-nokia-deadpool.patch` and build via GitHub Actions.
