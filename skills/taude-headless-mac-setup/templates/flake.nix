{
  description = "Headless Mac";

  inputs = {
    # Pinned to a reviewed commit; stage.sh fetches scripts from the same one.
    headless.url = "github:kunchenguid/headless/e9168b7977b39c488241fbfb62bbb12268cd2862";
    nixpkgs.follows = "headless/nixpkgs";
    nix-darwin.follows = "headless/nix-darwin";
  };

  outputs = { headless, nix-darwin, ... }: {
    darwinConfigurations.machine = nix-darwin.lib.darwinSystem {
      modules = [ headless.darwinModules.headless ./machine.nix ];
    };
  };
}
