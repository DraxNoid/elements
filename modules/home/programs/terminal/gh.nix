{ lib, config, ... }:
let
  program = "gh";
in
{
  options.elements = {
    ${program}.enable = lib.mkEnableOption "enables ${program}";
  };

  config = lib.mkIf config.elements.${program}.enable {
    programs.${program} = {
      enable = true;
      # Lets git push/pull over HTTPS with the token from `gh auth login`.
      gitCredentialHelper.enable = true;
      settings.git_protocol = "https";
    };
  };
}
