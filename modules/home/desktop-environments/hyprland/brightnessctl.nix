{ inputs, lib, config, pkgs, ...}: 

{    
    options.elements = {
        brightnessctl.enable = lib.mkEnableOption "enables brightnessctl";
    };

    config = lib.mkIf config.elements.brightnessctl.enable {
        home.packages = [ pkgs.brightnessctl ];
	};		
}