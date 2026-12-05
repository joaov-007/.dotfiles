{...}: {
  flake.modules.homeManager.dotfiles = {
    config,
    lib,
    ...
  }: let
    inherit (config.lib.file) mkOutOfStoreSymlink;

    # Single owner of every symlink from config/shared into $HOME. Modules
    # declare packages and programs; they never link files themselves.
    #
    # Every link is editable (out-of-store): it points into the checkout, so a
    # repo edit is live without a rebuild, and nothing is copied into the store.
    #
    # Pure eval can only list the tree through a flake-relative path, so the
    # walk below reads ../config/shared/.config from the flake source. The
    # symlink targets themselves use the real checkout path.
    tree = "${config.home.homeDirectory}/.dotfiles/config/shared";
    treeNix = ../../../../config/shared/.config;

    # Directories linked as one editable link instead of file by file. These
    # are rescanned or rewritten by their own tools and must stay whole.
    wholeDirs = [
      ".config/nvim"
      ".config/opencode/skills"
    ];

    # Paths under .config that another module owns (Nix generates them), so
    # they are never linked from the repo.
    unmanaged = [
      ".config/git/config" # programs.git generates this file
      ".config/noctalia/config.toml" # programs.noctalia imports and generates this file
    ];

    # Files and directories outside .config that are part of the config.
    # config/shared/.pi also holds runtime state (auth, npm, models-store),
    # so only these explicit paths are linked from it.
    extraLinks = [
      ".pi/agent/mcp.json"
      ".pi/agent/models.json"
      ".pi/agent/pi-fff.json"
      ".pi/agent/extensions/stylix-theme-sync.ts"
    ];

    # Recursive walk of .config. Returns paths relative to config/shared.
    # Whole directories are listed explicitly below, not discovered here:
    # gitignored content (e.g. opencode/skills) is absent from the flake
    # source, so the walk could never see it.
    # Symlinks in the source are rejected: a link in the repo would point
    # outside the managed tree.
    walk = rel: dir:
      lib.concatLists (lib.mapAttrsToList (name: type: let
        path = "${rel}/${name}";
      in
        if builtins.elem path wholeDirs
        then []
        else if builtins.elem path unmanaged
        then []
        else if type == "directory"
        then walk path (dir + "/${name}")
        else if type == "regular"
        then [path]
        else throw "dotfiles: symlink not allowed in config/shared: ${path}")
      (builtins.readDir dir));

    walked = walk ".config" treeNix;

    linkEntries = map (path: {
      name = path;
      value = {
        source = mkOutOfStoreSymlink "${tree}/${path}";
        recursive = false;
      };
    }) (walked ++ wholeDirs ++ extraLinks);
  in {
    home.file = builtins.listToAttrs linkEntries;
  };
}
