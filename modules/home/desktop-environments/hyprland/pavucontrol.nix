{ inputs, lib, config, pkgs, ...}: 

{    
    options.elements = {
        pavucontrol.enable = lib.mkEnableOption "enables pavucontrol";
    };

    config = lib.mkIf config.elements.pavucontrol.enable {
        home.packages = [ pkgs.pavucontrol ];
	};		
}