{
  moduleWithSystem,
  dotfilesRoot,
  ...
}: {
  flake.modules.homeManager.pi = moduleWithSystem ({
    pkgs,
    self',
    ...
  }: {
    config,
    lib,
    ...
  }: let
    colors = config.lib.stylix.colors;
    hex = name: "#${colors.${name}}";

    theme = {
      "$schema" = "https://pi.dev/schemas/theme.schema.json";
      name = "stylix";
      appearance = config.stylix.polarity;
      vars = {
        text = hex "base05";
        muted = hex "base04";
        dim = hex "base03";
        violet = hex "base0E";
        blue = hex "base0D";
        cyan = hex "base0C";
        green = hex "base0B";
        red = hex "base0F";
        yellow = hex "base0A";
        selectedBg = hex "base02";
      };
      colors = {
        accent = "violet";
        border = "dim";
        borderAccent = "violet";
        borderMuted = "selectedBg";
        success = "green";
        error = "red";
        warning = "yellow";
        muted = "muted";
        dim = "dim";
        text = "text";
        thinkingText = "muted";
        scrollbarTrack = "dim";
        scrollbarThumb = "muted";
        selectedBg = "selectedBg";
        searchMatchBg = "selectedBg";
        searchMatchText = "text";
        userMessageBg = "selectedBg";
        userMessageText = "text";
        customMessageBg = "selectedBg";
        customMessageText = "text";
        customMessageLabel = "violet";
        toolPendingBg = "selectedBg";
        toolSuccessBg = "selectedBg";
        toolErrorBg = "selectedBg";
        toolTitle = "text";
        toolOutput = "muted";
        mdHeading = "yellow";
        mdLink = "blue";
        mdLinkUrl = "muted";
        mdCode = "violet";
        mdCodeBlock = "green";
        mdCodeBlockBorder = "muted";
        mdQuote = "muted";
        mdQuoteBorder = "muted";
        mdHr = "muted";
        mdListBullet = "violet";
        toolDiffAdded = "green";
        toolDiffRemoved = "red";
        toolDiffContext = "muted";
        syntaxComment = "muted";
        syntaxKeyword = "violet";
        syntaxFunction = "blue";
        syntaxVariable = "text";
        syntaxString = "green";
        syntaxNumber = "yellow";
        syntaxType = "cyan";
        syntaxOperator = "blue";
        syntaxPunctuation = "muted";
        thinkingOff = "dim";
        thinkingMinimal = "muted";
        thinkingLow = "blue";
        thinkingMedium = "cyan";
        thinkingHigh = "violet";
        thinkingXhigh = "red";
        thinkingMax = "yellow";
        bashMode = "green";
      };
      export = {
        pageBg = hex "base00";
        cardBg = hex "base01";
        infoBg = hex "base02";
      };
    };

    fffExtension = "${self'.packages.pi-fff}/lib/node_modules/@ff-labs/pi-fff/src/index.ts";

    portableSettings = builtins.fromJSON (
      builtins.readFile (dotfilesRoot + "/config/shared/.pi/agent/settings.json")
    );

    portablePackages = portableSettings.packages or [];
    nixPackages = builtins.filter (pkg: pkg != "npm:@ff-labs/pi-fff@0.11.0") portablePackages;

    # Reuse the portable defaults, but install npm packages through Pi's own
    # catalog rather than copying the mutable agent directory into the store.
    settingsSeed = pkgs.writeText "pi-settings.seed.json" (builtins.toJSON (
      (builtins.removeAttrs portableSettings ["packages"])
      // {
        packages = nixPackages;
      }
    ));
  in {
    config = {
      home.packages = [pkgs.pi-coding-agent pkgs.nodejs];

      # Pi rewrites settings.json at runtime (theme, model, changelog notice).
      # Managing it as a store symlink made every rebuild see the rewritten
      # file as "in the way" and abort activation, which is why the generated
      # themes/stylix.json link was never installed. Seed the defaults once and
      # let Pi own the file afterwards.
      home.activation.piSettings = lib.hm.dag.entryAfter ["writeBoundary"] ''
        settingsFile="$HOME/.pi/agent/settings.json"
        if [ ! -e "$settingsFile" ]; then
          run mkdir -p "$HOME/.pi/agent"
          run install -m 0644 ${settingsSeed} "$settingsFile"
        fi
      '';

      # Auto-discovered from <agent-dir>/extensions, so settings stay app-owned
      # and an upgrade never leaves a stale store path in settings.json.
      home.file.".pi/agent/extensions/pi-fff.ts".source = fffExtension;

      home.file.".pi/agent/themes/stylix.json".text = builtins.toJSON theme;
    };
  });
}
