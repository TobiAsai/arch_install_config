#!/usr/bin/env bash
set -euo pipefail

# 請替換為你存放設定檔的 RAW 網址
REPO_URL="https://raw.githubusercontent.com/TobiAsai/arch_install_config/main"

echo "=== 1. 設定系統帳號與密碼（不會上傳至網路） ==="
# 因為腳本可能透過 curl | bash 執行，明確從 /dev/tty 讀取鍵盤輸入
read -rp "請輸入要建立的一般使用者名稱: " INPUT_USER </dev/tty
while [ -z "$INPUT_USER" ]; do
  read -rp "使用者名稱不可為空，請重新輸入: " INPUT_USER </dev/tty
done

while true; do
  read -rsp "請輸入使用者與 root 的共用密碼: " INPUT_PASS </dev/tty
  echo
  read -rsp "請再次輸入密碼確認: " INPUT_PASS_CONFIRM </dev/tty
  echo
  if [ -n "$INPUT_PASS" ] && [ "$INPUT_PASS" = "$INPUT_PASS_CONFIRM" ]; then
    break
  fi
  echo "兩次輸入不一致或密碼為空，請重試。"
done

HASH_PASS=$(openssl passwd -6 "$INPUT_PASS")
unset INPUT_PASS INPUT_PASS_CONFIRM

cat <<EOF >user_credentials.json
{
    "root_enc_password": "$HASH_PASS",
    "users": [
        {
            "enc_password": "$HASH_PASS",
            "groups": [],
            "sudo": true,
            "username": "$INPUT_USER"
        }
    ]
}
EOF
unset HASH_PASS

echo "=== 2. 下載安裝設定檔與後置腳本 ==="
curl -fsSL "$REPO_URL/user_configuration.json" -o user_configuration.json
curl -fsSL "$REPO_URL/post_install.sh" -o post_install.sh

echo "=== 3. 自動偵測目標硬碟 ==="
TARGET_DISK=$(lsblk -dpno NAME,TYPE,RM | awk '$2=="disk" && $3=="0" {print $1; exit}')

if [ -z "$TARGET_DISK" ]; then
  echo "錯誤：找不到可用的目標硬碟！"
  exit 1
fi

echo "將安裝至目標硬碟: $TARGET_DISK（5 秒後開始抹除並安裝，按 Ctrl+C 可取消）"
sleep 5
sed -i "s|/dev/nvme0n1|$TARGET_DISK|g" user_configuration.json

echo "=== 4. 執行 archinstall 無人值守安裝 ==="
archinstall --config user_configuration.json --creds user_credentials.json --silent

# 立即刪除包含密碼雜湊的暫存檔
rm -f user_credentials.json

echo "=== 5. 進入新系統執行後置配置 ==="
cp post_install.sh /mnt/root/post_install.sh
chmod +x /mnt/root/post_install.sh
arch-chroot /mnt /root/post_install.sh
rm -f /mnt/root/post_install.sh

echo "=== 全自動安裝完成！5 秒後自動重開機 ==="
sleep 5
reboot
