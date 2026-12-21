{ inputs, lib, config, pkgs, ...}: 

{    
    options.elements = {
        hyprshot.enable = lib.mkEnableOption "enables hyprshot";
    };

    config = lib.mkIf config.elements.hyprshot.enable {
        home.packages = [ pkgs.hyprshot ];
	};		
}