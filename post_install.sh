sudo pacman -Syu --needed \
  plasma-desktop plasma-login-manager plasma-nm plasma-pa plasma-firewall \
  plasma-systemmonitor plasma-thunderbolt plasma-browser-integration \
  powerdevil kscreen bluedevil breeze-gtk kde-gtk-config xsettingsd \
  dolphin konsole kate ark gwenview spectacle haruna kcalc filelight \
  kdeconnect kinfocenter kio-admin partitionmanager kwallet-pam kwalletmanager \
  kdegraphics-thumbnailers ffmpegthumbs ffmpegthumbnailer poppler-glib \
  gst-libav gst-plugin-dav1d gst-plugin-pipewire gst-plugins-bad gst-plugins-ugly \
  phonon-qt6-vlc vlc-plugins-all libdvdcss libgsf libopenraw \
  noto-fonts noto-fonts-cjk noto-fonts-emoji ttf-meslo-nerd ttf-liberation ttf-dejavu \
  firefox firefox-i18n-zh-tw bluez bluez-utils cups ufw power-profiles-daemon \
  avahi nss-mdns smartmontools unrar unzip p7zip btop fastfetch vim \
  flatpak starship eza bat dust procs zoxide fd ripgrep \
  plymouth snap-pac inotify-tools jq

sudo pacman -S --needed \
  intel-media-driver libva-intel-driver libvpl mesa vpl-gpu-rt \
  vulkan-intel vulkan-nouveau vulkan-radeon \
  xf86-video-amdgpu xf86-video-ati xf86-video-nouveau

sudo systemctl enable plasmalogin NetworkManager bluetooth cups ufw power-profiles-daemon avahi-daemon
sudo ufw default allow outgoing
sudo ufw default deny incoming
sudo ufw allow ssh
sudo ufw --force enable

chsh -s /usr/bin/fish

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

mkdir ~/.ssh
touch ~/.ssh/config
cat <<'EOF' >>~/.ssh/config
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

sudo pacman -S go rustup nodejs npm bun podman wezterm neovim
rustup default stable

mkdir ~/Work
git clone https://aur.archlinux.org/paru.git ~/Work/paru
cd ~/Work/paru/
makepkg -si

cd ~
paru -S limine-snapper-sync
paru -S limine-mkinitcpio-hook
sudo sed -i '/^HOOKS=/ s/filesystems/filesystems btrfs-overlayfs/' /etc/mkinitcpio.conf
sudo limine-update
