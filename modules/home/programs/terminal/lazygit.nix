{ inputs, lib, config, pkgs, ...}: 
let 
    program = "lazygit";
in {    
    options.elements = {
        ${program}.enable = lib.mkEnableOption "enables ${program}";
    };

    config = lib.mkIf config.elements.${program}.enable {
        programs.${program} = {
            enable = true;
            enableFishIntegration = lib.mkIf config.elements.fish.enable true;
        };
	};		
}
