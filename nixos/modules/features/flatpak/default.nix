{inputs, ...}: {
  # System layer: enables the flatpak service and portals.
  flake.modules.nixos.flatpak = {pkgs, ...}: {
    imports = [inputs.nix-flatpak.nixosModules.nix-flatpak];

    services.flatpak.enable = true;

    xdg.portal = {
      enable = true;
      extraPortals = [pkgs.xdg-desktop-portal-gtk];
    };
  };

  # User layer: per-user Flatpak apps, all from flathub.
  flake.modules.homeManager.flatpak = {
    imports = [inputs.nix-flatpak.homeManagerModules.nix-flatpak];

    services.flatpak.packages =
      map (appId: {
        inherit appId;
        origin = "flathub";
      }) [
        "com.bitwarden.desktop"
        "com.calibre_ebook.calibre"
        "com.github.tchx84.Flatseal"
        "io.gitlab.librewolf-community"
        "io.speedofsound.SpeedOfSound"
        "md.obsidian.Obsidian"
        "net.ankiweb.Anki"
        "org.gnome.Calculator"
        "org.onlyoffice.desktopeditors"
      ];
  };
}
