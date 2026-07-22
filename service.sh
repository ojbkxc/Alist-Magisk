#!/system/bin/sh
export PATH=/sbin:/system/sbin:/system/bin:/system/xbin

# 等待系统完全启动
until [ "$(getprop sys.boot_completed)" = "1" ]; do
  sleep 10
done

MODDIR=${0%/*}
CONF_DIR=/data/adb/alist
LOG_FILE="$CONF_DIR/alist.log"
DATA_DIR="$CONF_DIR/data"
TMP_DIR="$CONF_DIR/tmp"

log() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') $1" >> "$LOG_FILE"
}

mkdir -p "$CONF_DIR"
mkdir -p "$DATA_DIR"
mkdir -p "$TMP_DIR"
chmod 1777 "$TMP_DIR"
export TMPDIR="$TMP_DIR"

log "=== service.sh 启动 ==="

# 查找 alist 二进制（兼容多种位置）
ALIST_BIN=""
if [ -f "$MODDIR/alist_bin" ]; then
  ALIST_BIN="$MODDIR/alist_bin"
elif [ -f "/system/bin/alist" ]; then
  ALIST_BIN="/system/bin/alist"
else
  log "错误: 未找到 alist 二进制文件"
  exit 1
fi

chmod 755 "$ALIST_BIN" 2>/dev/null
log "二进制: $ALIST_BIN"
log "数据目录: $DATA_DIR"

# 启动函数
start_alist() {
  mkdir -p "$DATA_DIR"
  "$ALIST_BIN" server --data "$DATA_DIR" >> "$LOG_FILE" 2>&1 &
  log "Alist 已启动, PID=$!"
}

# 首次启动
start_alist

# 守护循环：每30秒检测一次，崩溃自动重启，检测到 disable 文件则退出
while true; do
  sleep 30

  # 检测 Magisk 模块是否被禁用（关闭模块后无需重启，30秒内自动停止服务）
  if [ -f "$MODDIR/disable" ]; then
    pkill -f "$ALIST_BIN" 2>/dev/null
    log "检测到模块已禁用，Alist 已停止"
    exit 0
  fi

  if ! pgrep -f "$ALIST_BIN" > /dev/null 2>&1; then
    log "Alist 进程已退出，正在重启..."
    start_alist
  fi
done