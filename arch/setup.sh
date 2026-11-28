#!/usr/bin/env bash
# Arch 桌面环境落地脚本（第二阶段：系统装好之后跑这个）
# 分工：
#   - 本脚本 = 系统层（root/pacman/systemd/内核/显示管理器/主题包）
#   - /opt/scripts/nix = 用户层（home-manager：CLI 工具、字体、niri/fcitx5/gtk 配置、user units）
# 不要在两边都装同一个命令，否则只会浪费空间并让「哪份生效」变得不可预测。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKGS="$ROOT/pkgs"
SYS="$ROOT/system"
REPO_NIX="/opt/scripts/nix"

log() { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }
die() { printf '\033[1;31merror: %s\033[0m\n' "$*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || die "需要 root 执行（sudo $0）"

# ---------- 1. archlinuxcn 仓库 & paru ----------
log "检查 archlinuxcn 仓库"
if ! grep -q '^\[archlinuxcn\]' /etc/pacman.conf; then
  tee -a /etc/pacman.conf >/dev/null <<'EOF'

[archlinuxcn]
SigLevel = Never
Server = https://mirrors.aliyun.com/archlinuxcn/$arch
EOF
  pacman -Sy --noconfirm
fi

log "检查 paru（paru 不能自己装自己，需要先 bootstrap）"
if ! command -v paru >/dev/null; then
  pacman -S --needed --noconfirm git base-devel
  tmp="$(mktemp -d)"
  git clone --depth=1 https://aur.archlinux.org/paru-bin.git "$tmp/paru-bin"
  chown -R nobody "$tmp"
  sudo -u nobody env HOME="$tmp" bash -c "cd '$tmp/paru-bin' && makepkg -si --noconfirm"
  rm -rf "$tmp"
fi

# ---------- 2. 装包 ----------
filter_list() { sed '/^\s*#/d;/^\s*$/d' "$1"; }

log "安装官方仓库包"
# shellcheck disable=SC2046
pacman -S --needed --noconfirm $(filter_list "$PKGS/pacman.txt")

log "安装 archlinuxcn / AUR 包"
# paru 需要非 root 用户；借用 SUDO_USER
run_as_user() {
  local u="${SUDO_USER:-}"
  [ -n "$u" ] && [ "$u" != root ] || die "请用普通用户 sudo 执行，paru 拒绝 root 构建"
  sudo -u "$u" paru -S --needed --noconfirm "$@"
}
mapfile -t AUR_PKGS < <(filter_list "$PKGS/aur.txt")
run_as_user "${AUR_PKGS[@]}"

# ---------- 3. 内核与引导 ----------
log "重建 initramfs（装了 linux 和 linux-lts 两个内核）"
mkinitcpio -P
log "刷新 grub 配置"
grub-mkconfig -o /boot/grub/grub.cfg

# ---------- 4. 系统配置 ----------
log "写入 sysctl / udev 规则"
install -Dm644 "$SYS/xx.conf" /etc/sysctl.d/xx.conf
install -Dm644 "$SYS/70-hidraw-uaccess.rules" /etc/udev/rules.d/70-hidraw-uaccess.rules
sysctl --system >/dev/null
udevadm control --reload-rules && udevadm trigger --subsystem-match=hidraw

# ---------- 5. 服务 ----------
log "启用系统服务"
systemctl enable chronyd.service \
                 gdm.service \
                 NetworkManager.service \
                 power-profiles-daemon.service \
                 sshd.service

# ---------- 6. 用户层 ----------
log "请切换回普通用户执行："
cat <<EOF
  cd $REPO_NIX
  home-manager switch --flake .#x
EOF
log "完成。用户级内容（CLI 工具、字体、niri/fcitx5/gtk 配置）由 home-manager 负责。"
