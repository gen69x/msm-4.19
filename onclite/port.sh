#!/bin/bash
# Run from the kernel root. Takes large files from hadad's 4.9 tree (pinned).
set -euo pipefail
SHA=6b32016a25077005a7f5a5b963ef4361ea0af29f
URL=https://codeberg.org/hadad/android_kernel_xiaomi_onclite.git
H=${HADAD_DIR:-/tmp/hadad49}
if [ ! -d "$H/.git" ]; then
  git init -q "$H"
  git -C "$H" fetch -q --depth 1 "$URL" "$SHA"
  git -C "$H" checkout -q FETCH_HEAD
fi
test "$(git -C "$H" rev-parse HEAD)" = "$SHA"
D=arch/arm64/boot/dts/vendor/qcom
mkdir -p $D/onclite-panels
# Panels: origin hadad arch/arm64/boot/dts/qcom (Copyright XiaoMi)
for p in boe-hx8394f shenchao-ili9881 truly-otm1901a; do
  cp "$H/arch/arm64/boot/dts/qcom/dsi-panel-$p-720p-video.dtsi" $D/onclite-panels/
done
cp onclite/onclite.dts $D/onclite.dts
L='dtb-$(CONFIG_MACH_XIAOMI_SAKURA) += daisy-titanium.dtb'
grep -qF "$L" $D/Makefile
grep -q onclite.dtb $D/Makefile || sed -i '/CONFIG_MACH_XIAOMI_SAKURA) += daisy-titanium.dtb/a dtb-$(CONFIG_MACH_XIAOMI_ONCLITE) += onclite.dtb' $D/Makefile
K=techpack/xiaomi-msm8953/mach/Kconfig
grep -q MACH_XIAOMI_ONCLITE $K || cat >> $K <<'K_EOF'

config MACH_XIAOMI_ONCLITE
	bool "Xiaomi Redmi 7 / Y3 (onclite)"
	depends on ARCH_MSM8953
	select MACH_FAMILY_XIAOMI_QRD_MSM8953
K_EOF
# No cpuss_dump node exists in this tree; drop the debug-only CPU TLB dump block.
sed -i '/^&cpuss_dump {/,/^};/d' $D/sdm632-cpu.dtsi
# Labels missing from this tree's msm8953.dtsi: mincpubw and the APSS0 CoreSight funnel.
sed -i '/mincpubw-cpufreq {/,/};/d' $D/sdm632.dtsi
sed -i '/#include "sdm632-coresight.dtsi"/d' $D/sdm632.dtsi
echo "port applied"
