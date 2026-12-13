#!/usr/bin/env bash
set -euo pipefail

# 自動抓出系統中第一個 UID >= 1000 的一般使用者
TARGET_USER=$(awk -F: '$3 >= 1000 && $1 != "nobody" {print $1; exit}' /etc/passwd)
echo "Target User: $TARGET_USER"

echo "=== 1. Configure Early KMS & Plymouth Splash ==="
KMS_MODS=""
lspci | grep -qiE "AMD.*(VGA|Display)" && KMS_MODS="$KMS_MODS amdgpu"
lspci | grep -qiE "Intel.*(VGA|Display)" && KMS_MODS="$KMS_MODS i915"
lspci | grep -qiE "NVIDIA.*(VGA|Display)" && KMS_MODS="$KMS_MODS nouveau"

if [ -n "$KMS_MODS" ]; then
  sed -i "s/^MODULES=(/MODULES=(${KMS_MODS# } /" /etc/mkinitcpio.conf
fi

# 在 udev 後面插入 plymouth 勾子並以 bgrt (主機板 Logo) 主題重建 initramfs
sed -i 's/\(HOOKS=.*udev\)/\1 plymouth/' /etc/mkinitcpio.conf
plymouth-set-default-theme -R bgrt

echo "=== 2. Suppress systemd fsck Console Output ==="
mkdir -p /etc/systemd/system/systemd-fsck-root.service.d
cat <<EOF >/etc/systemd/system/systemd-fsck-root.service.d/quiet.conf
[Service]
StandardOutput=null
StandardError=journal+console
EOF

echo "=== 3. Install AUR Helper (paru) ==="
echo "$TARGET_USER ALL=(ALL) NOPASSWD: ALL" >/etc/sudoers.d/99_temp_install
chmod 440 /etc/sudoers.d/99_temp_install

sudo -u "$TARGET_USER" bash -c '
    cd /tmp
    git clone https://aur.archlinux.org/paru-bin.git
    cd paru-bin
    makepkg -si --noconfirm
    cd /tmp && rm -rf paru-bin
'

echo "=== 4. Configure Limine + Snapper Boot Menu & Quiet Boot ==="
sudo -u "$TARGET_USER" paru -S --noconfirm --needed limine-mkinitcpio-hook limine-snapper-sync

# 將靜音開機參數寫入 /etc/default/limine（由 limine-mkinitcpio-hook 統一管理）
mkdir -p /etc/default
cat <<EOF >>/etc/default/limine
KERNEL_CMDLINE[default]+="quiet splash loglevel=3 rd.udev.log_level=3 vt.global_cursor_default=0"
EOF

# 配置 limine-snapper-sync 限制最多保留 8 個開機快照條目並套用靜音參數
if [ -f /etc/limine-snapper-sync.conf ]; then
  sed -i 's/^#*MAX_SNAPSHOT_ENTRIES=.*/MAX_SNAPSHOT_ENTRIES=8/' /etc/limine-snapper-sync.conf
  sed -i 's|^#*KERNEL_CMDLINE=.*|KERNEL_CMDLINE="quiet splash loglevel=3 rd.udev.log_level=3 vt.global_cursor_default=0"|' /etc/limine-snapper-sync.conf
fi

# 產生結構化的 Limine 選單與初始快照條目
limine-mkinitcpio

# 啟用 Snapper 定時任務與 Limine 快照同步服務
systemctl enable snapper-timeline.timer
systemctl enable snapper-cleanup.timer
systemctl enable limine-snapper-sync.service

# 清除暫時免密碼 sudo 權限
rm -f /etc/sudoers.d/99_temp_install

echo "=== 5. Configure Fish Shell & KDE Breeze Dark Theme ==="
if [ -n "$TARGET_USER" ]; then
  chsh -s /usr/bin/fish "$TARGET_USER"
  sudo -u "$TARGET_USER" xdg-user-dirs-update
  sudo -u "$TARGET_USER" lookandfeeltool -a org.kde.breezedark.desktop || true
fi

echo "=== Post-Install Complete ==="
