{
  config,
  projectRoot,
  ...
}:

let
  # 被纳管的配置文件（不含 .env 密钥文件）
  files = [
    "config.yaml"
    "config.ts"
    ".continuerc.json"
    ".continueignore"
    "package.json"
    "tsconfig.json"
  ];
in
{
  home.file = builtins.listToAttrs (
    map (name: {
      name = ".continue/${name}";
      value = {
        source = config.lib.file.mkOutOfStoreSymlink "${projectRoot}/home/.continue/${name}";
        force = true;
      };
    }) files
  );

  # 注意：~/.continue/.env 保存 DEEPSEEK_API_KEY 等密钥，不纳入 Nix 和 git 管理，保留在本地。
}
