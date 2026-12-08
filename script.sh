#!/bin/bash
set -euo pipefail
cd openwrt

clone_retry() {
  local repo="$1"
  local target="$2"
  for attempt in 1 2 3; do
    git clone --depth 1 "$repo" "$target" && return 0
    rm -rf "$target"
    sleep 5
  done
  echo "Failed to clone $repo after 3 attempts" >&2
  return 1
}
sed -i 's/192.168.1.1/192.168.110.249/g' package/base-files/files/bin/config_generate
sed -i 's@.*CYXluq4wUazHjmCDBCqXF*@#&@g' package/lean/default-settings/files/zzz-default-settings
# Add luci-app-adguardhome
file="package/lean/default-settings/files/zzz-default-settings"      ## 文件的路径
hostname_line="uci set system.@system[0].hostname='N1'"              ## 插入的内容（默认OpenWrtx86=替换为主机名）
if grep -q "uci set system.@system\[0\].hostname=" "$file"; then
    print_green "注意：已存在主机名，替换为新名称"
    sed -i "s|uci set system.@system\[0\].hostname=.*|$hostname_line|" "$file"
else
    print_green "注意：不存在主机名，插入新名称"
    sed -i "/uci commit system/i\\$hostname_line" "$file"
fi
# 修改wifi名称
sed -i 's/OpenWrt/N1/g' package/kernel/mac80211/files/lib/wifi/mac80211.sh


# Add luci-theme-opentomcat
clone_retry https://github.com/jerrykuku/luci-theme-argon.git theme-temp/luci-theme-argon
rm -rf theme-temp/luci-theme-argon/LICENSE
rm -rf theme-temp/luci-theme-argon/README.md
mv -f theme-temp/luci-theme-argon package/lean/
rm -rf theme-temp

# Add luci-app-amlogic
clone_retry https://github.com/ophub/luci-app-amlogic.git package-temp/luci-app-amlogic
mv -f package-temp/luci-app-amlogic/luci-app-amlogic package/lean/
rm -rf package-temp
