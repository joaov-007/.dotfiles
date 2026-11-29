{...}: {
  flake.modules.homeManager.opencode = {
    config,
    lib,
    sharedSkills,
    ...
  }: {
    config = lib.mkIf config.programs.sharedSkills.enable {
      # Out-of-store link: OpenCode auto-discovers ~/.config/opencode/skills,
      # so content changes from the sync script need no rebuild or switch.
      home.file.".config/opencode/skills" = {
        source = config.lib.file.mkOutOfStoreSymlink sharedSkills.openCodeSkills;
        recursive = false;
      };
    };
  };
}
