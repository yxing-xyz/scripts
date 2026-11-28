{ ... }:
# 字体策略的单一来源：界面/正文用 Noto，等宽用 ComicShannsMono。
# 用 binding="strong" 是为了压过系统 60-latin / 65-nonlatin 的默认
# prefer 规则（后者会把中文默认落到 Noto Sans CJK KR）。
{
  # 让 fontconfig 也能发现 ~/.nix-profile 里安装的字体
  fonts.fontconfig.enable = true;

  xdg.configFile."fontconfig/fonts.conf".text = ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "fonts.dtd">
    <fontconfig>
      <!-- 英文/正文：Noto Sans CJK SC（同时覆盖拉丁与中文），不再使用 Comic 系字体 -->
      <alias binding="strong">
        <family>sans-serif</family>
        <prefer>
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

      <!-- Chromium/Web 的 system-ui：同样走 Noto，避免网页正文变成 Comic 字体 -->
      <alias binding="strong">
        <family>system-ui</family>
        <prefer>
          <family>Noto Sans CJK SC</family>
        </prefer>
      </alias>
    </fontconfig>
  '';
}
