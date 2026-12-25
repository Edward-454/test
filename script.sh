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

ZZZ="package/lean/default-settings/files/zzz-default-settings"
cat >> $ZZZ <<-EOF
# 设置网络-旁路由模式
uci set network.lan.gateway='192.168.110.1'                     # 旁路由设置 IPv4 网关
uci set network.lan.dns='223.5.5.5 119.29.29.29'            # 旁路由设置 DNS(多个DNS要用空格分开)
uci set dhcp.lan.ignore='1'                                  # 旁路由关闭DHCP功能
uci delete network.lan.type                                  # 旁路由桥接模式-禁用
uci set network.lan.delegate='0'                             # 去掉LAN口使用内置的 IPv6 管理(若用IPV6请把'0'改'1')
uci set dhcp.@dnsmasq[0].filter_aaaa='0'                     # 禁止解析 IPv6 DNS记录(若用IPV6请把'1'改'0')

# 设置防火墙-旁路由模式
uci set firewall.@defaults[0].syn_flood='0'                  # 禁用 SYN-flood 防御
uci set firewall.@defaults[0].flow_offloading='0'           # 禁用基于软件的NAT分载
uci set firewall.@defaults[0].flow_offloading_hw='0'       # 禁用基于硬件的NAT分载
uci set firewall.@defaults[0].fullcone='0'                   # 禁用 FullCone NAT
uci set firewall.@defaults[0].fullcone6='0'                  # 禁用 FullCone NAT6
uci set firewall.@zone[0].masq='1'                             # 启用LAN口 IP 动态伪装

# 旁路IPV6需要全部禁用
uci del network.lan.ip6assign                                 # IPV6分配长度-禁用
uci del dhcp.lan.ra                                             # 路由通告服务-禁用
uci del dhcp.lan.dhcpv6                                        # DHCPv6 服务-禁用
uci del dhcp.lan.ra_management                               # DHCPv6 模式-禁用


uci commit dhcp
uci commit network
uci commit firewall

EOF



echo "==> 清理悬空软链（feeds 目录已删除、又没有补回来的那些包）"
if [ -d package/feeds ]; then
  find package/feeds -xtype l -delete
fi
echo "悬空软链数量: $(find package/feeds -xtype l 2>/dev/null | wc -l)"

echo "✅ packages.sh 完成"
