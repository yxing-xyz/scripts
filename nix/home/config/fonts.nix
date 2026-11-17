{ ... }:
# 字体策略的单一来源：英文/等宽 ComicShannsMono，中文回退 Noto CJK SC。
# 用 binding="strong" 是为了压过系统 60-latin / 65-nonlatin 的默认
# prefer 规则（后者会把中文默认落到 Noto Sans CJK KR）。
{
  # 让 fontconfig 也能发现 ~/.nix-profile 里安装的字体
  fonts.fontconfig.enable = true;

  xdg.configFile."fontconfig/fonts.conf".text = ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "fonts.dtd">
    <fontconfig>
      <!-- 英文：ComicShannsMono Nerd Font；中文回退：Noto Sans CJK SC -->
      <alias binding="strong">
        <family>sans-serif</family>
        <prefer>
          <family>ComicShannsMono Nerd Font</family>
          <family>Noto Sans CJK SC</family>
        </prefer>
      </alias>

      <alias binding="strong">
        <family>serif</family>
        <prefer>
          <family>Noto Serif</family>
          <family>Noto Serif CJK SC</family>
        </prefer>
      </alias>

      <!-- 等宽：ComicShannsMono Nerd Font；中文回退：Noto Sans Mono CJK SC -->
      <alias binding="strong">
        <family>monospace</family>
        <prefer>
          <family>ComicShannsMono Nerd Font</family>
          <family>Noto Sans Mono CJK SC</family>
        </prefer>
      </alias>

      <!-- Chromium/Web 的 system-ui -->
      <alias binding="strong">
        <family>system-ui</family>
        <prefer>
          <family>ComicShannsMono Nerd Font</family>
          <family>Noto Sans CJK SC</family>
        </prefer>
      </alias>
    </fontconfig>
  '';
}
