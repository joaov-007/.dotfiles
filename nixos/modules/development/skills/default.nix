{moduleWithSystem, ...}: {
  flake.modules.homeManager.sharedSkills = moduleWithSystem ({pkgs, ...}: {
    config,
    lib,
    symlinkRoot,
    ...
  }: let
    # Canonical skill content is owned by Code Wizard and produced by
    # config/shared/bin/sync-skills. Nix wires the generated directories into
    # each tool's discovery path; it never rewrites canonical skill text.
    canonical = "${symlinkRoot}/config/shared/skills";
    openCodeSkills = "${symlinkRoot}/config/shared/.config/opencode/skills";
    piSkills = "${symlinkRoot}/config/shared/.pi/agent/skills";

    # Generate the Pi extension from the trusted-source option itself, so the
    # extension and the option can never drift to different directories.
    trustedLoader = pkgs.writeText "pi-trusted-skills.ts" ''
      import { existsSync } from "node:fs";
      import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

      const trustedSources: string[] = ${builtins.toJSON config.programs.sharedSkills.trustedSources};

      export default function (pi: ExtensionAPI) {
        pi.on("resources_discover", () => ({
          skillPaths: trustedSources.filter((path) => existsSync(path)),
        }));
      }
    '';
  in {
    options.programs.sharedSkills = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Wire the canonical shared skill tree into Pi and OpenCode.";
      };
      trustedSources = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [canonical];
        defaultText = lib.literalExpression ''[ "${symlinkRoot}/config/shared/skills" ]'';
        description = "Trusted directories Pi scans for skills at startup and reload.";
      };
      piExtension = lib.mkOption {
        type = lib.types.path;
        default = trustedLoader;
        description = "Pi extension generated from programs.sharedSkills.trustedSources.";
      };
    };

    config = {
      _module.args.sharedSkills = {
        inherit canonical openCodeSkills piSkills;
      };

      # OpenBot cannot read arbitrary out-of-store paths. Activation stages
      # copies of each SKILL.md into its workspace for the registry handoff;
      # the canonical tree remains the source of truth.
      home.activation.stageOpenBotSkills = lib.mkIf config.programs.sharedSkills.enable (
        lib.hm.dag.entryAfter ["writeBoundary"] ''
          src="${canonical}"
          dest="$HOME/.config/openbot/skills"
          if [ -d "$src" ]; then
            rm -rf -- "$dest"
            mkdir -p -- "$dest"
            for dir in "$src"/*/; do
              [ -f "$dir/SKILL.md" ] || continue
              slug=$(basename "$dir")
              mkdir -p -- "$dest/$slug"
              cp -- "$dir/SKILL.md" "$dest/$slug/SKILL.md"
            done
          fi
        ''
      );
    };
  });
}
