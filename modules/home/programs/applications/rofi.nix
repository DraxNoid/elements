{ inputs, lib, config, pkgs, ...}: 

{    
    options.elements = {
        rofi.enable = lib.mkEnableOption "enables rofi";
    };

    config = lib.mkIf config.elements.rofi.enable {
        home.packages = [ pkgs.rofi ];
	};		
}
