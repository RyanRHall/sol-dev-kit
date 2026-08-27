{ pkgs, ... }:

{
  packages = [
    pkgs.echidna
    pkgs.git
    pkgs.glow
    pkgs.lcov
    pkgs.lintspec
    pkgs.slither-analyzer
  ];

  languages.solidity.enable = true;
  languages.solidity.foundry.enable = true;

  languages.javascript.enable = true;
  languages.javascript.bun.enable = true;
  languages.javascript.bun.install.enable = true;

  languages.python.enable = true;
  languages.python.uv.enable = true;
  languages.python.uv.sync.enable = true;
  languages.python.venv.enable = true;

  languages.go.enable = true;

  tasks."devenv:go:install" = {
    exec = "go install tool";
    before = [ "devenv:enterShell" ];
  };

  tasks."devenv:solidity:soldeer" = {
    exec = "forge soldeer install";
    before = [ "devenv:enterShell" ];
  };

  scripts.aderyn-check.exec = "aderyn --stdout | glow";
}
