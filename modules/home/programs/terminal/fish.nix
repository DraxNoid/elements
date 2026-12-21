{ lib, config, ...}:
let
    repo = config.elements.shared.repoPath;
in
{
    options.elements = {
        fish.enable = lib.mkEnableOption "enables fish";
    };

    config = lib.mkIf config.elements.fish.enable {
        programs.fish = {
            enable = true;
            interactiveShellInit = lib.mkIf config.elements.starship.enable ''
                starship init fish | direnv hook fish | source
            '';                
            shellAliases = {
                mnt = "cd /run/user/$(id -u)/gvfs"; 
            };
            # Function bodies only: home-manager wraps each in `function <name> ... end`.
            # Uses the clan CLI from the repo's dev shell, so its version matches flake.lock.
            functions = {
                rebuild = ''
                    if test (count $argv) -eq 0
                        echo "Usage: rebuild <machine>..."
                        return 1
                    end
                    nix develop ${repo} --command clan machines update $argv --flake ${repo}
                '';
                flake-update = ''
                    if test (count $argv) -eq 0
                        echo "Usage: flake-update <machine>..."
                        return 1
                    end
                    nix flake update --flake ${repo}; and rebuild $argv
                '';
            };
        };
	};		
}
