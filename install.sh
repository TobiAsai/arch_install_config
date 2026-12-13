#!/usr/bin/env bash
set -euo pipefail

# 若透過 curl | bash 執行，請替換為你存放設定檔的實際 RAW 網址
REPO_URL="https://raw.githubusercontent.com/TobiAsai/arch_install_config/main"

echo "=== 1. Set User and Root Password (Local Only) ==="
read -rp "Enter username to create: " INPUT_USER </dev/tty
while [ -z "$INPUT_USER" ]; do
  read -rp "Username cannot be empty, enter again: " INPUT_USER </dev/tty
done

while true; do
  read -rsp "Enter password for user and root: " INPUT_PASS </dev/tty
  echo
  read -rsp "Confirm password: " INPUT_PASS_CONFIRM </dev/tty
  echo
  if [ -n "$INPUT_PASS" ] && [ "$INPUT_PASS" = "$INPUT_PASS_CONFIRM" ]; then
    break
  fi
  echo "Passwords do not match or are empty, please try again."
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

echo "=== 2. Check Configuration Files ==="
if [ ! -f "user_configuration.json" ]; then
  curl -fsSL "$REPO_URL/user_configuration.json" -o user_configuration.json
fi
if [ ! -f "post_install.sh" ]; then
  curl -fsSL "$REPO_URL/post_install.sh" -o post_install.sh
fi

echo "=== 3. Detect Target Disk & Calculate Btrfs Size ==="
TARGET_DISK=$(lsblk -dpno NAME,TYPE,RM | awk '$2=="disk" && $3=="0" {print $1; exit}')

if [ -z "$TARGET_DISK" ]; then
  echo "Error: No suitable target disk found!"
  exit 1
fi

# 取得整顆硬碟總位元組數，扣除前 8 GiB (8590983168 B) 與尾端 2 MiB (2097152 B) GPT 備份區緩衝
DISK_BYTES=$(blockdev --getsize64 "$TARGET_DISK")
BTRFS_SIZE=$((DISK_BYTES - 8590983168 - 2097152))

echo "Target Disk: $TARGET_DISK (Btrfs Partition Size: $((BTRFS_SIZE / 1024 / 1024 / 1024)) GiB)"
echo "Wiping disk and starting installation in 5 seconds... Press Ctrl+C to abort."
sleep 5

# 使用 Python 精準寫入裝置路徑與第二分區位元組數（避免 archinstall Unit 列舉錯誤）
python3 -c '
import json, sys
with open("user_configuration.json", "r") as f:
    cfg = json.load(f)
dev = cfg["disk_config"]["device_modifications"][0]
dev["device"] = sys.argv[1]
dev["partitions"][1]["size"]["unit"] = "B"
dev["partitions"][1]["size"]["value"] = int(sys.argv[2])
with open("user_configuration.json", "w") as f:
    json.dump(cfg, f, indent=4)
' "$TARGET_DISK" "$BTRFS_SIZE"

echo "=== 4. Run Unattended archinstall ==="
archinstall --config user_configuration.json --creds user_credentials.json --silent

# 立即刪除包含密碼雜湊的暫存檔
rm -f user_credentials.json

echo "=== 5. Run Post-Install Script in Chroot ==="
cp post_install.sh /mnt/root/post_install.sh
chmod +x /mnt/root/post_install.sh
arch-chroot /mnt /root/post_install.sh
rm -f /mnt/root/post_install.sh

echo "=== Installation Complete! Rebooting in 5 seconds... ==="
sleep 5
reboot
