SKIPMOUNT=true
PROPFILE=false
POSTFSDATA=false
LATESTARTSERVICE=true

# 复制二进制到模块根目录（参照 cloudflare-Magisk / lucky_Magisk）
if [ -f "$MODPATH/system/bin/alist" ]; then
  cp "$MODPATH/system/bin/alist" "$MODPATH/alist_bin"
fi

# 设置执行权限
if [ -f "$MODPATH/alist_bin" ]; then
  set_perm $MODPATH/alist_bin 0 0 0755
  ui_print "- Alist 二进制文件就绪"

  # 首次安装时预初始化数据目录，设置密码并配置本地存储
  DATA_DIR=/data/adb/alist/data
  if [ ! -f "$DATA_DIR/config.json" ]; then
    mkdir -p "$DATA_DIR"
    ui_print "- 正在初始化数据目录..."
    PASSWORD_OUTPUT=$("$MODPATH/alist_bin" admin set admin --data "$DATA_DIR" 2>/dev/null)
    PASSWORD=$(echo "$PASSWORD_OUTPUT" | grep "password:" | awk '{print $NF}')
    if [ -n "$PASSWORD" ]; then
      ui_print "----------------------------------"
      ui_print "  初始管理员密码：$PASSWORD"
      ui_print "----------------------------------"
    else
      ui_print "- 密码将在首次启动后生成，查看日志获取"
    fi

    # 预创建本地存储（参照 AListLiteAndroid：/storage/emulated/0 → /本地存储）
    DATA_DB="$DATA_DIR/data.db"
    if [ -f "$DATA_DB" ]; then
      if command -v sqlite3 > /dev/null 2>&1; then
        EXISTING=$(sqlite3 "$DATA_DB" "SELECT COUNT(*) FROM x_storages WHERE mount_path='/本地存储';" 2>/dev/null)
        if [ "$EXISTING" = "0" ]; then
          sqlite3 "$DATA_DB" "INSERT INTO x_storages (mount_path, \"order\", driver, addition, status, modified, webdav_policy, enable_sign, disabled, disable_index) VALUES ('/本地存储', 0, 'Local', '{\"root_folder_path\":\"/storage/emulated/0\",\"thumbnail\":false,\"thumb_cache_folder\":\"\",\"show_hidden\":true,\"mkdir_perm\":\"777\",\"recycle_bin_path\":\"delete permanently\"}', 'work', datetime('now'), 'native_proxy', 0, 0, 0);" 2>/dev/null && \
            ui_print "- 本地存储已配置：/storage/emulated/0 → /本地存储"
        else
          ui_print "- 本地存储已存在，跳过"
        fi
      else
        ui_print "- 未找到 sqlite3，请手动添加本地存储（路径：/storage/emulated/0）"
      fi
    fi
  else
    ui_print "- 检测到已有配置，保留原密码"
  fi
else
  ui_print "! 警告：未找到 Alist 二进制文件，模块可能无法正常工作"
fi

ui_print "----------------------------------"
ui_print "  Alist 文件管理 安装成功"
ui_print "----------------------------------"
ui_print "管理面板：http://手机IP:5244"
ui_print "配置目录：/data/adb/alist/data/"
ui_print "日志文件：/data/adb/alist/alist.log"
ui_print "----------------------------------"