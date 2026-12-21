{ lib, config, ...}: 

{
    options.elements = {
        tmux.enable = lib.mkEnableOption "enables tmux";
    };

    config = lib.mkIf config.elements.tmux.enable {
        programs.tmux = {
            enable = true;
        };
    };
}