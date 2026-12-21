{ inputs, lib, config, pkgs, ...}: 

{    
    options.elements = {
        mako.enable = lib.mkEnableOption "enables mako";
    };

    config = lib.mkIf config.elements.mako.enable {
       	services.mako = {
            enable = true;
            settings = {
                "default-timeout" = 3000;
            };
        };
	};		
}