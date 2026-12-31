# Glances 4: Homepage's Glances widgets speak the v3/v4 API, and Glances 5
# (nixpkgs' version) wraps every list in {"data": [...]}, which breaks them.
# Drop this once Homepage supports Glances 5.
{ glances, fetchFromGitHub, python3Packages }:
glances.overridePythonAttrs (old: {
  version = "4.5.11";
  src = fetchFromGitHub {
    owner = "nicolargo";
    repo = "glances";
    tag = "v4.5.11";
    hash = "sha256-cUjbQUBeo5GDV9nXNGSl6+FSXctE8HlMbhkwKgXKzog=";
  };
  patches = [ ];
  # The test settings are written for Glances 5.
  doCheck = false;
  dependencies = (old.dependencies or [ ]) ++ [ python3Packages.defusedxml ];
})
