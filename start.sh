#!/bin/sh
set -e

# ============================================================
# lxserver + xray 一体启动脚本
# 用途：让 lxserver 通过香港 vless 节点出站，绕过国内音乐平台的地域风控
# ============================================================

XRAY_CONFIG="${XRAY_CONFIG:-/etc/xray/config.json}"
XRAY_HTTP_PROXY="http://127.0.0.1:10809"

if [ "${ENABLE_XRAY}" = "true" ] && [ -f "$XRAY_CONFIG" ]; then
  echo "[start] launching xray with $XRAY_CONFIG"
  xray run -c "$XRAY_CONFIG" &
  XRAY_PID=$!

  # 等 xray 起来（最多 10 秒）
  i=0
  while [ $i -lt 10 ]; do
    if wget -q -O /dev/null --timeout=2 --proxy=off http://127.0.0.1:10809 2>/dev/null \
       || nc -z 127.0.0.1 10809 2>/dev/null; then
      echo "[start] xray http proxy is up on 127.0.0.1:10809"
      break
    fi
    i=$((i + 1))
    sleep 1
  done

  export HTTP_PROXY="$XRAY_HTTP_PROXY"
  export HTTPS_PROXY="$XRAY_HTTP_PROXY"
  export http_proxy="$XRAY_HTTP_PROXY"
  export https_proxy="$XRAY_HTTP_PROXY"
  echo "[start] lxserver outbound goes through xray (HK node)"

  # xray 挂了就把整个容器带下去，交给平台重启
  trap 'kill $XRAY_PID 2>/dev/null' EXIT INT TERM
else
  echo "[start] ENABLE_XRAY not true, running lxserver directly"
fi

exec node index.js
