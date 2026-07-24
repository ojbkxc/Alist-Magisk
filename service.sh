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

# 等待服务就绪后再进行自动配置
sleep 3

# HTTP 请求封装（自动选择可用的客户端：curl > wget）
http_post() {
  local url="$1" data="$2" auth="$3"
  if command -v curl > /dev/null 2>&1; then
    if [ -n "$auth" ]; then
      curl -s -H "Content-Type: application/json" -H "Authorization: Bearer $auth" -d "$data" "$url" 2>/dev/null
    else
      curl -s -H "Content-Type: application/json" -d "$data" "$url" 2>/dev/null
    fi
  elif command -v wget > /dev/null 2>&1; then
    if [ -n "$auth" ]; then
      wget -q -O - --header="Content-Type: application/json" --header="Authorization: Bearer $auth" --post-data="$data" "$url" 2>/dev/null
    else
      wget -q -O - --header="Content-Type: application/json" --post-data="$data" "$url" 2>/dev/null
    fi
  else
    return 1
  fi
}

# 兜底：如果 customize.sh 阶段未能配置本地存储，在此完成
PENDING_FLAG="$CONF_DIR/.pending_storage_config"
if [ -f "$PENDING_FLAG" ]; then
  log "检测到待处理的存储配置..."
  DATA_DB="$DATA_DIR/data.db"

  # 等待数据库就绪（server 已启动，最多等 10 秒）
  for i in 1 2 3 4 5 6 7 8 9 10; do
    if [ -f "$DATA_DB" ]; then
      log "数据库已就绪"
      break
    fi
    sleep 1
  done

  if [ -f "$DATA_DB" ] && command -v sqlite3 > /dev/null 2>&1; then
    # 优先 sqlite3 — 更快更可靠，无需网络
    log "使用 sqlite3 配置存储..."
    EXISTING=$(sqlite3 "$DATA_DB" "SELECT COUNT(*) FROM x_storages WHERE mount_path='/本地存储';" 2>/dev/null)
    if [ "$EXISTING" = "0" ]; then
      sqlite3 "$DATA_DB" "INSERT INTO x_storages (mount_path, \"order\", driver, addition, status, modified, webdav_policy, enable_sign, disabled, disable_index) VALUES ('/本地存储', 0, 'Local', '{\"root_folder_path\":\"/storage/emulated/0\",\"thumbnail\":false,\"thumb_cache_folder\":\"\",\"show_hidden\":true,\"mkdir_perm\":\"777\",\"recycle_bin_path\":\"delete permanently\"}', 'work', datetime('now'), 'native_proxy', 0, 0, 0);" 2>/dev/null && {
        log "本地存储已配置：/storage/emulated/0 → /本地存储"
        rm -f "$PENDING_FLAG"
      }
    else
      log "本地存储已存在，跳过"
      rm -f "$PENDING_FLAG"
    fi
  else
    # sqlite3 不可用，尝试通过 API 配置
    log "sqlite3 不可用，尝试通过 API 配置..."
    STORAGE_JSON='{"mount_path":"/本地存储","order":0,"driver":"Local","addition":"{\"root_folder_path\":\"/storage/emulated/0\",\"thumbnail\":false,\"thumb_cache_folder\":\"\",\"show_hidden\":true,\"mkdir_perm\":\"777\",\"recycle_bin_path\":\"delete permanently\"}","status":"work","webdav_policy":"native_proxy","enable_sign":false,"disabled":false,"disable_index":false}'

    # 登录获取 token
    LOGIN_RESP=$(http_post "http://localhost:5244/api/auth/login" '{"username":"admin","password":"admin"}')
    TOKEN=$(echo "$LOGIN_RESP" | grep -o '"token":"[^"]*"' | head -1 | cut -d'"' -f4)

    if [ -n "$TOKEN" ]; then
      ADD_RESP=$(http_post "http://localhost:5244/api/admin/storage/create" "$STORAGE_JSON" "$TOKEN")
      if echo "$ADD_RESP" | grep -q '"code":200'; then
        log "本地存储已通过 API 配置：/storage/emulated/0 → /本地存储"
        rm -f "$PENDING_FLAG"
      else
        log "API 配置存储失败，响应: $ADD_RESP"
      fi
    else
      log "API 登录失败，无法自动配置存储（无 curl/wget 或服务未就绪），响应: $LOGIN_RESP"
    fi
  fi
fi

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