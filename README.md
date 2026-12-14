# 用Archinstall 安裝minimal 之後的配置腳本  

## 用archinstall時  

記得勾選limine, plymouth, snapper, 和所有的其他安裝選項(比如Bluetooth, Pipewire, NetworkManager), type選擇minimal, 硬碟/boot要留4096 MiB以上, 記得選擇所有的notofonts  

## HOOKS參考  

HOOKS=(base udev plymouth autodetect microcode modconf kms keyboard keymap consolefont block filesystems btrfs-overlayfs fsck)
