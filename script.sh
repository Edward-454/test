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
rm -rf feeds/packages/net/{xray-core,v2ray-geodata,sing-box,chinadns-ng,dns2socks,hysteria,ipt2socks,microsocks,naiveproxy,shadowsocks-rust,shadowsocksr-libev,simple-obfs,tcping,v2ray-plugin,xray-plugin,geoview,shadow-tls,smartdns}
sed -i 's/192.168.1.1/192.168.110.249/g' package/base-files/files/bin/config_generate

# Add luci-app-adguardhome
file="package/lean/default-settings/files/zzz-default-settings"      ## 文件的路径
hostname_line="uci set system.@system[0].hostname='Rdemik60'"              ## 插入的内容（默认OpenWrtx86=替换为主机名）
if grep -q "uci set system.@system\[0\].hostname=" "$file"; then
    echo "注意：已存在主机名，替换为新名称"
    sed -i "s|uci set system.@system\[0\].hostname=.*|$hostname_line|" "$file"
else
    echo "注意：不存在主机名，插入新名称"
    sed -i "/uci commit system/i\\$hostname_line" "$file"
fi
# 修改wifi名称
sed -i 's/Phicomm_n1/tedt/g' package/kernel/mac80211/files/lib/wifi/mac80211.sh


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


# Add pwpage
clone_retry https://github.com/Openwrt-Passwall/openwrt-passwall-packages.git package-temp/pwpage
mv -f package-temp/pwpage package/lean/
rm -rf package-temp

# Add luci-app-openlist2
clone_retry https://github.com/sbwml/luci-app-openlist2.git package-temp/luci-app-openlist2
mv -f package-temp/luci-app-openlist2 package/lean/
rm -rf package-temp
sed -i '$a src-git smpackage https://github.com/kenzok8/small-package' feeds.conf.default
./scripts/feeds update -a
 # golang 需要 1.27，替换官方 golang
rm -rf feeds/packages/lang/golang
git clone https://github.com/kenzok8/golang -b 1.27 feeds/packages/lang/golang
./scripts/feeds install -a
rm -rf feeds/smpackage/{base-files,dnsmasq,firewall*,fullconenat,libnftnl,nftables,ppp,opkg,ucl,upx,vsftpd*,miniupnpd-iptables,wireless-regdb}

