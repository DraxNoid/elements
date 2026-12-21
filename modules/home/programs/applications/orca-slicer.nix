{ inputs, lib, config, pkgs, ...}: 

{    
    options.elements = {
        orca-slicer.enable = lib.mkEnableOption "enables orca-slicer";
    };

    config = lib.mkIf config.elements.orca-slicer.enable {
        home.packages = [ pkgs.orca-slicer ];
	};		
}
