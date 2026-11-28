# home.nix
{ inputs, pkgs, ... }:
{
  imports = [
    ./options.nix
    ./home/develop.nix
    ./home/config/zellij.nix
    ./home/config/fastfetch.nix
    ./home/config/fonts.nix
    ./home/config/lazygit.nix
    ./home/config/git.nix
    ./home/config/ssh.nix
    ./home/config/codex.nix
    ./home/config/continue.nix
    ./home/config/opencode.nix
    ./home/config/zsh.nix
    ./home/config/gtk.nix
    ./home/config/autostart.nix
    ./home/config/emacs.nix
    ./home/config/alacritty.nix
    ./home/config/niri.nix
    ./home/config/dconf.nix
    ./home/config/fcitx5.nix
    ./home/config/environment.nix
    ./home/config/systemd.nix
  ];
  home.sessionVariables = {
    # 基础 Wayland 支持
    NIXOS_OZONE_WL = "1";
    ELECTRON_OZONE_PLATFORM_HINT = "auto";

    # 针对虚拟机或特定 GPU 的图形优化
    NIXOS_OZONE_GFX_BURST = "1";

    # 如果你用的是 Niri/Noctalia，建议额外增加这两行解决 Java 应用(如 DBeaver)的显示问题
    _JAVA_AWT_WM_NONREPARENTING = "1";
    ANKI_WAYLAND = "1";
  };

  home.sessionVariables = {
    EDITOR = "vim";
    LANG = "zh_CN.UTF-8";
    LC_CTYPE = "zh_CN.UTF-8";
    COLORTERM = "truecolor";
  };

  home.packages = with pkgs; [
    gawk
    gnugrep
    gnused
    uutils-coreutils-noprefix
    util-linux
    findutils
    procps
    nvd
    vim
    git
    lazygit
    lazydocker
    git-lfs
    curl
    unzip
    p7zip
    fastfetch
    htop
    docker-client
    skopeo
    difftastic
    umoci
    nixfmt
    nix-tree
    lsof
    file
    aria2
    efibootmgr
    pciutils
    usbutils
    rsync
    jq
    dig
    iputils
    iproute2
    dnslookup
    ripgrep
    python3
    sing-box
    xray
    # zsh依赖
    bat
    lsd
    fzf
    zoxide
    fd
    trash-cli
    sshuttle
    yazi
    tealdeer
    direnv
    netcat-openbsd
    # net-tools
    zellij
    # Wayland 桌面命令行工具（DMS/niri 截图、剪贴板流转）
    wl-clipboard
    grim
    slurp
    swappy
    openssl
    (pkgs.callPackage ./pkgs/trzsz { })
    inputs.home-manager.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
