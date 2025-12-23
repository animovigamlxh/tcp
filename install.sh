#!/bin/bash

# =================================================================
# Script: tcp_persist.sh
# Description: 将当前 sysctl 临时 TCP 参数永久化并开启 BBR
# Author: Gemini Thought Partner
# =================================================================

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

echo -e "${GREEN}===> 开始持久化当前的 TCP 优化参数...${NC}"

# 检查 root 权限
if [ "$EUID" -ne 0 ]; then 
  echo -e "${RED}错误: 请使用 sudo 或 root 权限运行此脚本${NC}"
  exit 1
fi

# 获取当前内存运行的参数
CURRENT_RMEM=$(sysctl -n net.ipv4.tcp_rmem)
CURRENT_WMEM=$(sysctl -n net.ipv4.tcp_wmem)

echo -e "读取到当前参数:"
echo -e " - rmem: ${GREEN}$CURRENT_RMEM${NC}"
echo -e " - wmem: ${GREEN}$CURRENT_WMEM${NC}"

# 备份文件
CONF_FILE="/etc/sysctl.conf"
BACKUP_FILE="/etc/sysctl.conf.bak.$(date +%Y%m%d_%H%M%S)"
cp $CONF_FILE $BACKUP_FILE
echo -e "已备份原始配置至: $BACKUP_FILE"

# 移除旧配置并写入新配置
sed -i '/net.ipv4.tcp_rmem/d' $CONF_FILE
sed -i '/net.ipv4.tcp_wmem/d' $CONF_FILE
sed -i '/net.core.default_qdisc/d' $CONF_FILE
sed -i '/net.ipv4.tcp_congestion_control/d' $CONF_FILE

cat <<EOF >> $CONF_FILE
# TCP Window Optimization per BDP calculation
net.ipv4.tcp_rmem = $CURRENT_RMEM
net.ipv4.tcp_wmem = $CURRENT_WMEM
# BBR Congestion Control
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
EOF

# 应用配置
sysctl -p > /dev/null

echo -e "${GREEN}===> 成功！配置已永久写入 $CONF_FILE${NC}"
echo -e "你可以通过执行 'sysctl net.ipv4.tcp_congestion_control' 确认 BBR 状态。"
