{inputs, ...}: {
  # System layer: enables the flatpak service and portals.
  flake.modules.nixos.flatpak = {pkgs, ...}: {
    imports = [inputs.nix-flatpak.nixosModules.nix-flatpak];

    services.flatpak.enable = true;

    # Weekly system-wide Flatpak updates (nix-flatpak timer, default onCalendar).
    services.flatpak.update.auto.enable = true;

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
        "md.obsidian.Obsidian"
        "net.ankiweb.Anki"
        "org.gnome.Calculator"
        "org.localsend.localsend_app"
        "org.onlyoffice.desktopeditors"
      ];

    # Weekly user Flatpak updates (nix-flatpak timer, default onCalendar).
    services.flatpak.update.auto.enable = true;

    # Bibata lives in /nix/store, which the sandbox can't read by default.
    # Expose the store read-only and pin the cursor theme and size.
    services.flatpak.overrides.settings.global = {
      Context.filesystems = ["/nix/store:ro"];
      Environment = {
        XCURSOR_THEME = "Bibata-Modern-Ice";
        XCURSOR_SIZE = "20";
      };
    };

    services.flatpak.overrides.settings."io.gitlab.librewolf-community" = {
      Context.devices = ["all"];
      Context.sockets = ["pipewire"];
    };
  };
}
