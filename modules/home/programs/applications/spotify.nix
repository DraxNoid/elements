{ inputs, lib, config, pkgs, ...}: 

{    
    options.elements = {
        spotify.enable = lib.mkEnableOption "enables spotify";
    };

    config = lib.mkIf config.elements.spotify.enable {
        home.packages = [ pkgs.spotify ];
	};		
}
