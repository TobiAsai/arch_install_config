#!/usr/bin/env bash

# 啟用 pacman 彩色輸出、進度條吃豆人動畫與詳細套件列表
sudo sed -i 's/^#Color/Color/' /etc/pacman.conf
sudo sed -i 's/^#VerbosePkgLists/VerbosePkgLists/' /etc/pacman.conf
grep -q '^ILoveCandy' /etc/pacman.conf || sudo sed -i '/^Color/a ILoveCandy' /etc/pacman.conf

sudo pacman -Syu --needed \
  base-devel fish git openssh \
  plasma-desktop plasma-login-manager plasma-nm plasma-pa plasma-firewall \
  plasma-systemmonitor plasma-thunderbolt plasma-browser-integration \
  powerdevil kscreen bluedevil breeze-gtk kde-gtk-config xsettingsd \
  dolphin konsole kate ark spectacle filelight \
  kdeconnect kinfocenter kio-admin partitionmanager kwallet-pam kwalletmanager \
  kdegraphics-thumbnailers ffmpegthumbs ffmpegthumbnailer poppler-glib \
  gst-libav gst-plugin-dav1d gst-plugin-pipewire gst-plugins-bad gst-plugins-ugly \
  phonon-qt6-vlc vlc-plugins-all libdvdcss libgsf libopenraw \
  noto-fonts noto-fonts-cjk noto-fonts-emoji ttf-meslo-nerd ttf-liberation ttf-dejavu \
  bluez bluez-utils cups ufw power-profiles-daemon \
  avahi nss-mdns smartmontools unrar unzip p7zip btop fastfetch vim \
  flatpak starship eza bat dust procs zoxide fd ripgrep \
  plymouth snap-pac inotify-tools jq btrfs-assistant \
  fwupd man-db wl-clipboard plasma-disks lazygit less

sudo pacman -S --needed \
  intel-media-driver libva-intel-driver libvpl mesa vpl-gpu-rt \
  vulkan-intel vulkan-nouveau vulkan-radeon \
  xf86-video-amdgpu xf86-video-ati xf86-video-nouveau

sudo systemctl enable plasmalogin NetworkManager bluetooth cups ufw power-profiles-daemon avahi-daemon
sudo ufw default allow outgoing
sudo ufw default deny incoming
sudo ufw allow ssh
sudo ufw --force enable

# chsh -s /usr/bin/fish
sudo usermod -s /usr/bin/fish "$USER"

mkdir -p ~/.config/fish
cat <<'EOF' >~/.config/fish/config.fish
if status is-interactive
    starship init fish | source

    # 啟動 zoxide 智慧目錄跳轉
    zoxide init fish | source

    # 使用 alias 替換基礎檢視指令
    alias ls='eza --icons --group-directories-first'
    alias ll='eza -l --icons --git --group-directories-first'
    alias la='eza -la --icons --git --group-directories-first'
    alias tree='eza --tree --icons'
    alias cat='bat'
    alias top='btop'
    alias du='dust'
    alias ps='procs'

    # 使用 abbr 替換搜尋指令（輸入後按空白鍵會自動展開，方便加參數）
    abbr -a grep rg
    abbr -a find fd
end
EOF

starship preset nerd-font-symbols -o ~/.config/starship.toml

mkdir -p ~/.ssh
touch ~/.ssh/config
cat <<'EOF' >~/.ssh/config
Host github.com
  Hostname ssh.github.com
  Port 443
  User git

Host gitlab.com
  Hostname altssh.gitlab.com
  Port 443
  User git

Host codeberg.org
  Hostname ssh.codeberg.org
  Port 2222
  User git
EOF
chmod 700 ~/.ssh && chmod 600 ~/.ssh/config

sudo pacman -S --needed fcitx5-im fcitx5-chewing fcitx5-qt fcitx5-gtk fcitx5-chinese-addons fcitx5-rime
sudo tee -a /etc/environment <<EOF
XMODIFIERS=@im=fcitx
EOF
mkdir -p ~/.local/share/fcitx5/rime
touch ~/.local/share/fcitx5/rime/default.custom.yaml
cat <<'EOF' >~/.local/share/fcitx5/rime/default.custom.yaml
patch:
  ascii_composer/good_old_caps_lock: false
  ascii_composer/switch_key:
    Caps_Lock: noop
    Shift_L: noop
    Shift_R: noop
    Control_L: noop
    Control_R: noop
EOF

sudo pacman -S --needed go rustup nodejs npm bun podman wezterm neovim scrcpy cmus \
  cmake ninja clang gdb lldb podman-compose zed
rustup default stable

mkdir -p ~/Work
git clone https://aur.archlinux.org/paru.git ~/Work/paru
cd ~/Work/paru/
makepkg -si

cd ~
paru -S --needed arch-update-bin catppuccin-plasma-colorscheme-macchiato
arch-update --tray --enable
arch-update --check --enable
sudo pacman -S --needed xdg-terminal-exec
touch ~/.config/xdg-terminals.list
cat <<'EOF' >~/.config/xdg-terminals.list
org.wezfurlong.wezterm.desktop
com.mitchellh.ghostty.desktop
kitty.desktop
Alacritty.desktop
EOF

paru -S --needed zerx-lab-fluxdown-bin brave-origin-bin

cd ~
paru -S --needed limine-snapper-sync limine-mkinitcpio-hook
# 調整 mkinitcpio HOOKS：加入 btrfs-overlayfs
sudo sed -i '/^HOOKS=/s/\bfilesystems\b/filesystems btrfs-overlayfs/' /etc/mkinitcpio.conf
# sudo sed -i '/^HOOKS=/s/\budev\b/systemd/; /^HOOKS=/s/\bkeymap consolefont\b/sd-vconsole/; /^HOOKS=/s/\bfilesystems\b/filesystems btrfs-overlayfs/' /etc/mkinitcpio.conf
# sudo sed -i '/^HOOKS=/s/\budev\b/systemd plymouth/; /^HOOKS=/s/\bkeymap consolefont\b/sd-vconsole/; /^HOOKS=/s/\bfilesystems\b/filesystems btrfs-overlayfs/' /etc/mkinitcpio.conf

# 動態取得目前根分區 PARTUUID 並寫入 Limine 靜默啟動設定
# ROOT_PARTUUID=$(findmnt -no PARTUUID /)
# sudo tee /etc/default/limine <<EOF
# ESP_PATH="/boot"
# KERNEL_CMDLINE[default]="root=PARTUUID=${ROOT_PARTUUID} zswap.enabled=0 rootflags=subvol=@ rw rootfstype=btrfs quiet splash loglevel=3 rd.udev.log_level=3 vt.global_cursor_default=0 systemd.show_status=auto rd.systemd.show_status=auto"
# EOF
# sudo plymouth-set-default-theme -R bgrt
# sudo tee /etc/default/limine <<EOF
# ESP_PATH="/boot"
# KERNEL_CMDLINE[default]="root=PARTUUID=${ROOT_PARTUUID} zswap.enabled=0 rootflags=subvol=@ rw rootfstype=btrfs quiet loglevel=3 rd.udev.log_level=3 vt.global_cursor_default=0 systemd.show_status=auto rd.systemd.show_status=auto"
# EOF

# 抑制核心層級的即時警訊輸出至螢幕
# echo "kernel.printk = 3 3 3 3" | sudo tee /etc/sysctl.d/20-quiet-printk.conf

# 重新生成 initramfs 並同步 Limine 與 Snapper 選單
sudo limine-update
sudo limine-snapper-sync

# 修改limine 選單時間
sudo sed -i 's/^timeout:[[:space:]]*[0-9]\+/timeout: 7/' /boot/limine.conf
sudo limine-update
sudo limine-snapper-sync

fish -c 'set -U fish_greeting ""'

flatpak install -y flathub \
  org.kde.haruna org.kde.kcalc org.kde.elisa \
  org.kde.okular org.kde.koko org.kde.kolourpaint org.kde.skanpage \
  io.podman_desktop.PodmanDesktop io.github.db_mobile.resonance \
  com.github.tchx84.Flatseal it.mijorus.gearlever
