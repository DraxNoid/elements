{ inputs, lib, config, pkgs, ...}: 
let 
    package = "webcord";
in {    
    options.elements = {
        ${package}.enable = lib.mkEnableOption "enables ${package}";
    };

    config = lib.mkIf config.elements.${package}.enable {
        home.packages = [ pkgs.${package} ];
	};		
}
