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
    if command -v curl > /dev/null 2>&1; then
      ui_print "- 正在配置本地存储..."
      "$MODPATH/alist_bin" server --data "$DATA_DIR" > /dev/null 2>&1 &
      SERVER_PID=$!
      for i in $(seq 1 15); do
        sleep 1
        curl -s http://127.0.0.1:5244/api/public/settings > /dev/null 2>&1 && break
      done
      TOKEN=$(curl -s -X POST http://127.0.0.1:5244/api/auth/login \
        -H "Content-Type: application/json" \
        -d '{"username":"admin","password":"admin"}' | grep -o '"token":"[^"]*"' | cut -d'"' -f4)
      if [ -n "$TOKEN" ] && [ ${#TOKEN} -lt 200 ]; then
        curl -s -X POST http://127.0.0.1:5244/api/admin/storage/create \
          -H "Content-Type: application/json" \
          -H "Authorization: $TOKEN" \
          -d '{"mount_path":"/本地存储","order":0,"driver":"Local","addition":"{\"root_folder_path\":\"/storage/emulated/0\",\"thumbnail\":false,\"thumb_cache_folder\":\"\",\"show_hidden\":true,\"mkdir_perm\":\"777\",\"recycle_bin_path\":\"delete permanently\"}","proxy":{"webdav_policy":"native_proxy"},"enable_sign":false}' > /dev/null 2>&1
        ui_print "- 本地存储已配置：/storage/emulated/0 → /本地存储"
      else
        ui_print "- 本地存储自动配置失败，请手动添加"
      fi
      kill $SERVER_PID 2>/dev/null
      sleep 1
    else
      ui_print "- 未找到 curl，请手动添加本地存储（路径：/storage/emulated/0）"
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