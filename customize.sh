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