{ inputs, lib, config, pkgs, ...}: 
let 
    program = "jellyfin";
in {    
    options.elements = {
        ${program}.enable = lib.mkEnableOption "enables ${program}";
    };

    config = lib.mkIf config.elements.${program}.enable {
        home.packages = [ pkgs.jellyfin-desktop ];
	};		
}
