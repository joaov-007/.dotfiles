{self, ...}: {
  perSystem = {
    pkgs,
    system,
    lib,
    ...
  }: let
    bacon = self.nixosConfigurations.bacon.config;
    home = bacon.home-manager.users.joaov;
    global = home.services.flatpak.overrides.settings.global;
    onlyoffice = home.services.flatpak.overrides.settings."org.onlyoffice.desktopeditors";
  in {
    # Pure config assertions: no NixOS closure build, so they can run on any
    # system supported by the pinned nixpkgs (x86_64-darwin was dropped in 26.11).
    checks = lib.optionalAttrs (system != "x86_64-darwin") {
      flatpak = assert lib.asserts.assertMsg
      (onlyoffice.Context.sockets == ["x11"])
      "OnlyOffice must have X11 socket access";
      assert lib.asserts.assertMsg (builtins.elem "/nix/store:ro" global.Context.filesystems)
      "Flatpak apps must read /nix/store read-only so the Bibata cursor resolves";
      assert lib.asserts.assertMsg
      (global.Environment.XCURSOR_THEME == bacon.stylix.cursor.name)
      "Flatpak apps must use the same cursor theme as Stylix";
      assert lib.asserts.assertMsg
      (global.Environment.XCURSOR_SIZE == toString bacon.stylix.cursor.size)
      "Flatpak apps must use the same cursor size as Stylix";
        pkgs.runCommand "flatpak-check" {} "touch $out";
    };
  };
}
