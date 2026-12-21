{ lib, config, ...}: 

{
    options.elements = {
        git.enable = lib.mkEnableOption "enables git";
    };

    config = lib.mkIf config.elements.git.enable {
        programs.git = {
            enable = true;
            signing = {
                format = null;
            };
        };
    };
}