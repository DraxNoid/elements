{ inputs, lib, config, pkgs, ...}: 

{    
    options.elements = {
        libnotify.enable = lib.mkEnableOption "enables libnotify";
    };

    config = lib.mkIf config.elements.libnotify.enable {
        home.packages = [ pkgs.libnotify ];
	};		
}