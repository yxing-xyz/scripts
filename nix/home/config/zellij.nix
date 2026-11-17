{
  config,
  pkgs,
  projectRoot,
  ...
}:

{
  xdg.configFile."zellij/config.kdl".source =
    config.lib.file.mkOutOfStoreSymlink "${projectRoot}/home/.config/zellij/config.kdl";

  xdg.configFile."zellij/layouts/dev-opencode.kdl".source =
    config.lib.file.mkOutOfStoreSymlink "${projectRoot}/home/.config/zellij/layouts/dev-opencode.kdl";
}
