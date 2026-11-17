{
  config,
  projectRoot,
  ...
}:

{
  # OpenCode 主配置
  xdg.configFile."opencode/cli.json" = {
    source = config.lib.file.mkOutOfStoreSymlink "${projectRoot}/home/.config/opencode/cli.json";
    force = true;
  };

  # OpenCode 全局指令
  xdg.configFile."opencode/AGENTS.md" = {
    source = config.lib.file.mkOutOfStoreSymlink "${projectRoot}/home/.config/opencode/AGENTS.md";
    force = true;
  };

  # 注意：service.json 包含本地服务密码，不纳入 Nix 和 git 管理，保留在 ~/.config/opencode/ 原地。
}
