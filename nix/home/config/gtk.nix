{
  config,
  pkgs,
  projectRoot,
  ...
}:

let
  theme = import ./theme.nix;
  themeDir = "/usr/share/themes/${theme.gtk}/gtk-4.0";

  gtk3Settings = ''
    [Settings]
    gtk-theme-name=${theme.gtk}
    gtk-icon-theme-name=${theme.icon}
    gtk-font-name=${theme.font}
    gtk-cursor-theme-name=${theme.cursor}
    gtk-cursor-theme-size=${toString theme.cursorSize}
    gtk-toolbar-style=GTK_TOOLBAR_ICONS
    gtk-toolbar-icon-size=GTK_ICON_SIZE_LARGE_TOOLBAR
    gtk-button-images=0
    gtk-menu-images=0
    gtk-sound-theme-name=freedesktop
    gtk-enable-event-sounds=0
    gtk-enable-input-feedback-sounds=0
    gtk-error-bell=1
    gtk-xft-antialias=1
    gtk-xft-hinting=0
    gtk-xft-hintstyle=hintnone
    gtk-xft-rgba=rgb
    gtk-application-prefer-dark-theme=0
  '';

  gtk4Settings = ''
    [Settings]
    gtk-theme-name=${theme.gtk}
    gtk-icon-theme-name=${theme.icon}
    gtk-font-name=${theme.font}
    gtk-cursor-theme-name=${theme.cursor}
    gtk-cursor-theme-size=${toString theme.cursorSize}
    gtk-sound-theme-name=freedesktop
    gtk-error-bell=1
    gtk-application-prefer-dark-theme=0
  '';

  gtkrc2 = ''
    # 由 home-manager 生成，请修改 nix/home/config/theme.nix
    gtk-theme-name="${theme.gtk}"
    gtk-icon-theme-name="${theme.icon}"
    gtk-font-name="${theme.font}"
    gtk-cursor-theme-name="${theme.cursor}"
    gtk-cursor-theme-size=${toString theme.cursorSize}
    gtk-toolbar-style=GTK_TOOLBAR_ICONS
    gtk-toolbar-icon-size=GTK_ICON_SIZE_LARGE_TOOLBAR
    gtk-button-images=0
    gtk-menu-images=0
    gtk-sound-theme-name="freedesktop"
    gtk-enable-event-sounds=0
    gtk-enable-input-feedback-sounds=0
    gtk-error-bell=1
    gtk-xft-antialias=1
    gtk-xft-hinting=0
    gtk-xft-hintstyle="hintnone"
    gtk-xft-rgba="rgb"
  '';
in
{
  # -------------------------------------------------------------------------
  # GTK 设置：由 theme.nix 统一生成，不再手工维护
  # 注意：这里只接管具体文件，不接管 gtk-3.0 / gtk-4.0 整个目录，
  #       因为 DMS 还会往目录里写 dank-colors.css。
  # -------------------------------------------------------------------------
  xdg.configFile."gtk-3.0/settings.ini".text = gtk3Settings;
  xdg.configFile."gtk-3.0/gtk.css".text = ''
    @import url("dank-colors.css");
  '';

  xdg.configFile."gtk-4.0/settings.ini".text = gtk4Settings;
  xdg.configFile."gtk-4.0/gtk.css".source =
    config.lib.file.mkOutOfStoreSymlink "${themeDir}/gtk.css";
  xdg.configFile."gtk-4.0/gtk-dark.css".source =
    config.lib.file.mkOutOfStoreSymlink "${themeDir}/gtk-dark.css";
  xdg.configFile."gtk-4.0/assets".source =
    config.lib.file.mkOutOfStoreSymlink "${themeDir}/assets";

  # GTK 文件选择器的书签，保留在 dotfiles 里方便直接编辑
  xdg.configFile."gtk-3.0/bookmarks".source =
    config.lib.file.mkOutOfStoreSymlink "${projectRoot}/home/.config/gtk-3.0/bookmarks";

  # GTK2
  home.file.".gtkrc-2.0".text = gtkrc2;

  # 光标主题的默认入口
  home.file.".icons/default/index.theme".text = ''
    [Icon Theme]
    Name=Default
    Comment=Default Cursor Theme
    Inherits=${theme.cursor}
  '';

  # -------------------------------------------------------------------------
  # 应用启动参数
  # -------------------------------------------------------------------------
  xdg.configFile."code-flags.conf".source =
    config.lib.file.mkOutOfStoreSymlink "${projectRoot}/home/.config/code-flags.conf";
  xdg.configFile."code-flags.conf".force = true;

  xdg.configFile."qq-flags.conf".source =
    config.lib.file.mkOutOfStoreSymlink "${projectRoot}/home/.config/qq-flags.conf";
  xdg.configFile."qq-flags.conf".force = true;
}
