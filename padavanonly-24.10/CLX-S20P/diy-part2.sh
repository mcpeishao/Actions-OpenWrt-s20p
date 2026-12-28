#!/bin/bash
#
# Copyright (c) 2019-2020 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part2.sh
# Description: OpenWrt DIY script part 2 (After ./scripts/feeds update -a, Before ./scripts/feeds install -a)
#
##-----Disable cgroup v1 for dockerd------
sed -i '/select PACKAGE_cgroupfs-mount/d' feeds/packages/utils/dockerd/Config.in

rm -rf feeds/packages/net/open-app-filter
git clone https://github.com/destan19/OpenAppFilter package/OpenAppFilter
##-----Update golang for luci-app-openlist2------
rm -rf feeds/packages/lang/golang
git clone https://github.com/sbwml/packages_lang_golang -b 26.x feeds/packages/lang/golang
git clone https://github.com/sbwml/luci-app-openlist2 package/openlist
git clone https://github.com/lgs2007m/luci-app-easytier package/luci-app-easytier
git clone https://github.com/gdy666/luci-app-lucky package/lucky
##-----Fix nginx.config for luci-app-quickfile------
cat > feeds/packages/net/nginx-util/files/nginx.config << 'EOF'

config main global
	option uci_enable 'true'

config server '_lan'
	option server_name '_lan'
	list listen '80 default_server'
	list listen '[::]:80 default_server'
	list include 'conf.d/*.locations'
	option access_log 'off; # logd openwrt'
EOF
git clone https://github.com/sbwml/luci-app-quickfile package/quickfile
git clone --depth=1 https://github.com/LazuliKao/luci-theme-fluent /tmp/luci-theme-fluent
cp -a /tmp/luci-theme-fluent/package/* package/
rm -rf /tmp/luci-theme-fluent
git clone https://github.com/eamonxg/luci-theme-shadcn package/luci-theme-shadcn
rm -rf feeds/luci/themes/luci-theme-argon
git clone https://github.com/jerrykuku/luci-theme-argon package/luci-theme-argon
##-----------------Add OpenClash meta core------------------
curl -sL -m 30 --retry 2 https://raw.githubusercontent.com/vernesong/OpenClash/core/master/meta/clash-linux-arm64.tar.gz -o /tmp/clash.tar.gz
tar zxvf /tmp/clash.tar.gz -C /tmp >/dev/null 2>&1
chmod +x /tmp/clash >/dev/null 2>&1
mkdir -p feeds/luci/applications/luci-app-openclash/root/etc/openclash/core
mv /tmp/clash feeds/luci/applications/luci-app-openclash/root/etc/openclash/core/clash_meta >/dev/null 2>&1
rm -rf /tmp/clash.tar.gz >/dev/null 2>&1
##-----------------Delete DDNS's examples-----------------
sed -i '/myddns_ipv4/,$d' feeds/packages/net/ddns-scripts/files/etc/config/ddns
##-----------------Display fixed frequency info for MT7986A-----------------
sed -i '/"mediatek"\/\*|"mvebu"\/\*)/i "mediatek/filogic")\n\tcpu_freq="2.0GHz" ;;' package/emortal/autocore/files/generic/cpuinfo

##-----------------AdGuardHome / MosDNS LuCI-----------------
## immortalwrt 24.10 luci feed has no luci-app-adguardhome / luci-app-mosdns,
## so CONFIG_PACKAGE_*=y alone gets silently dropped by make defconfig.
git clone --depth=1 https://github.com/rufengsuixing/luci-app-adguardhome package/luci-app-adguardhome
sed -i "s|option workdir.*|option workdir '/etc/AdGuardHome'|; s|option binpath.*|option binpath '/usr/bin/AdGuardHome'|" package/luci-app-adguardhome/root/etc/config/AdGuardHome
rm -rf feeds/packages/net/mosdns feeds/packages/net/v2ray-geodata
git clone --depth=1 https://github.com/sbwml/luci-app-mosdns -b v5 package/mosdns
git clone --depth=1 https://github.com/sbwml/v2ray-geodata package/v2ray-geodata

##-----------------Parental control / anti-addiction-----------------
git clone --depth=1 https://github.com/sirpdboy/luci-app-parentcontrol package/luci-app-parentcontrol
git clone --depth=1 https://github.com/sirpdboy/luci-app-timecontrol package/luci-app-timecontrol
sed -i 's|rm -f /tmp/luci-\*|rm -rf /tmp/luci-*|' package/luci-app-timecontrol/luci-app-timecontrol/Makefile

##-----------------Default WiFi SSID/key-----------------
mkdir -p package/base-files/files/etc/uci-defaults
cat > package/base-files/files/etc/uci-defaults/98-s20p-wifi <<'EOS'
#!/bin/sh
for i in 0 1; do
  band=$(uci -q get wireless.radio${i}.band)
  if [ "$band" = "5g" ]; then ssid="S20P_5G"; else ssid="S20P"; fi
  uci -q set wireless.default_radio${i}.ssid="$ssid"
  uci -q set wireless.default_radio${i}.encryption="psk2+ccmp"
  uci -q set wireless.default_radio${i}.key="12345678"
  uci -q set wireless.radio${i}.disabled="0"
done
uci commit wireless
exit 0
EOS
chmod +x package/base-files/files/etc/uci-defaults/98-s20p-wifi
