# Contract tests for the dynamic skill loader (Tech Yoda's ADR).
#
# Contract:
#   - canonical skills live in config/shared/skills/<id>/SKILL.md
#   - frontmatter has name, description and optional example-prompt
#   - no secrets, .env/key files, escaping symlinks or remote fetches at load
#   - Nix owns wiring for OpenCode, Pi and OpenBot; runtime owns content refresh
#   - adding a skill directory must be enough: no per-tool config edits
#
# Checks that need canonical skills skip until Code Wizard lands that tree.
# The wiring check fails until all three tools are wired, so gaps are visible.
{self, ...}: {
  perSystem = {
    pkgs,
    system,
    lib,
    ...
  }: let
    root = ../../..;
    skillsRoot = root + "/config/shared/skills";
    binRoot = root + "/config/shared/bin";
    opencodeConfig = root + "/config/shared/.config/opencode/opencode.json";
    piConfig = root + "/config/shared/.pi/agent/settings.json";

    bacon = self.nixosConfigurations.bacon.config;
    home = bacon.home-manager.users.joaov;
    canonicalPiSource = "${bacon.users.users.joaov.home}/.dotfiles/config/shared/skills";
    hmTargets = builtins.attrNames home.home.file ++ builtins.attrNames (home.xdg.configFile or {});
    activationText = lib.concatStringsSep "\n" (
      map (entry: toString (entry.data or "")) (builtins.attrValues (home.home.activation or {}))
    );
    wired = {
      pi = builtins.elem canonicalPiSource home.programs.pi.trustedSkillSources;
      opencode = builtins.any (name: lib.hasInfix "opencode" name && lib.hasInfix "skill" name) hmTargets;
      openbot =
        builtins.any (
          name:
            (lib.hasInfix "openbot" name || lib.hasInfix ".agents/skills" name || lib.hasInfix ".claude/skills" name)
            && lib.hasInfix "skill" name
        )
        hmTargets
        || (lib.hasInfix "openbot" activationText && lib.hasInfix "skills" activationText && lib.hasInfix "config/shared/skills" activationText);
    };

    exists = builtins.pathExists;
    entries = path:
      if exists path
      then builtins.attrNames (builtins.readDir path)
      else [];

    skillSlugs = lib.filter (name: exists (skillsRoot + "/${name}/SKILL.md")) (entries skillsRoot);
    skillData =
      map (slug: {
        inherit slug;
        text = builtins.readFile (skillsRoot + "/${slug}/SKILL.md");
      })
      skillSlugs;

    syncNames = ["sync-skills" "sync-skills.sh" "skills-sync"];
    syncName = lib.findFirst (name: exists (binRoot + "/${name}")) null syncNames;

    python = pkgs.python3.withPackages (ps: [ps.pyyaml]);
    skillsJson = pkgs.writeText "skills.json" (builtins.toJSON skillData);

    skip = name: reason:
      pkgs.runCommand name {} ''
        printf 'SKIP: %s\n' ${lib.escapeShellArg reason} > $out
      '';

    wiring =
      pkgs.runCommand "skills-wiring-check" {
        nativeBuildInputs = [pkgs.python3];
      } ''
        export WIRED=${pkgs.writeText "wired.json" (builtins.toJSON wired)}
        missing=$(python3 -c 'import json, os; print(" ".join(k for k, v in json.load(open(os.environ["WIRED"])).items() if not v))')
        if [ -n "$missing" ]; then
          printf 'FAIL: canonical skills dir not wired for: %s\n' "$missing" >&2
          printf 'Expected Home Manager skill paths / Pi trusted sources to include config/shared/skills\n' >&2
          exit 1
        fi
        printf 'PASS: canonical skills dir wired for opencode, pi and openbot\n' > $out
      '';

    frontmatter =
      if skillSlugs == []
      then skip "skills-frontmatter-check" "no config/shared/skills/*/SKILL.md yet"
      else
        pkgs.runCommand "skills-frontmatter-check" {
          nativeBuildInputs = [python];
        } ''
          export SKILLS_JSON=${skillsJson}
          python - <<'PY'
          import json, os, sys
          import yaml

          with open(os.environ["SKILLS_JSON"]) as handle:
              skills = json.load(handle)

          problems = []
          for item in skills:
              slug, text = item["slug"], item["text"]
              lines = text.splitlines()
              if not lines or lines[0].strip() != "---":
                  problems.append(f"{slug}: missing opening --- frontmatter delimiter")
                  continue
              if "---" not in lines[1:]:
                  problems.append(f"{slug}: missing closing --- frontmatter delimiter")
                  continue
              block = "\n".join(lines[1:lines.index("---", 1)])
              try:
                  data = yaml.safe_load(block)
              except yaml.YAMLError as err:
                  problems.append(f"{slug}: invalid YAML frontmatter: {err}")
                  continue
              if not isinstance(data, dict):
                  problems.append(f"{slug}: frontmatter must be a YAML mapping")
                  continue
              if data.get("name") != slug:
                  problems.append(f"{slug}: name must match the directory slug")
              description = data.get("description")
              if not isinstance(description, str) or not description.strip():
                  problems.append(f"{slug}: description must be a non-empty string")
              if "example-prompt" in data and not isinstance(data["example-prompt"], str):
                  problems.append(f"{slug}: example-prompt must be a string")

          if problems:
              print("FAIL: skill frontmatter", file=sys.stderr)
              for problem in problems:
                  print(f"  - {problem}", file=sys.stderr)
              sys.exit(1)
          print(f"PASS: {len(skills)} skill(s) have valid frontmatter")
          PY
          touch $out
        '';

    secrets =
      if ! exists skillsRoot
      then skip "skills-secrets-check" "no config/shared/skills tree yet"
      else
        pkgs.runCommand "skills-secrets-check" {
          src = skillsRoot;
          nativeBuildInputs = [python];
        } ''
          cd $src
          python - <<'PY'
          import os, re, sys

          token = re.compile(r"(?:sk-[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|xox[baprs]-[A-Za-z0-9-]{10,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30,})")
          private_key = re.compile(r"-----BEGIN (?:RSA |EC |DSA |OPENSSH )?PRIVATE KEY-----")
          credential = re.compile(r"(?i)\b(?:api[_-]?key|access[_-]?token|auth[_-]?token|password|passwd|secret)\b\s*[:=]\s*['\"]?[A-Za-z0-9+/_=-]{20,}")
          placeholder = re.compile(r"(?i)(<[^>]+>|placeholder|change_me|your[-_ ]|example|xxxx|\$\{|\{env:)")
          keyfile = re.compile(r"(?i)(\.env([.-].*)?$|\.pem$|\.key$|id_rsa|credential|secret)")

          findings = []
          for directory, _, files in os.walk(".", followlinks=False):
              for name in files:
                  path = os.path.join(directory, name)
                  relative = os.path.relpath(path, ".")
                  if keyfile.search(name):
                      findings.append(f"{relative}: credential/key file")
                  try:
                      with open(path, encoding="utf-8") as handle:
                          lines = handle.readlines()
                  except (OSError, UnicodeDecodeError):
                      continue
                  for number, line in enumerate(lines, 1):
                      if placeholder.search(line):
                          continue
                      for label, pattern in (
                          ("token prefix", token),
                          ("private key", private_key),
                          ("literal credential", credential),
                      ):
                          if pattern.search(line):
                              findings.append(f"{relative}:{number}: {label}")
                              break

          if findings:
              print("FAIL: secret-looking values in skill content", file=sys.stderr)
              for finding in findings:
                  print(f"  - {finding}", file=sys.stderr)
              sys.exit(1)
          print("PASS: no secret patterns or key files in skill content")
          PY
          touch $out
        '';

    symlinks =
      if ! exists skillsRoot
      then skip "skills-symlink-check" "no config/shared/skills tree yet"
      else
        pkgs.runCommand "skills-symlink-check" {
          src = skillsRoot;
          nativeBuildInputs = [python];
        } ''
          cd $src
          python - <<'PY'
          import os, sys

          root = os.path.realpath(".")
          escaping = []
          for directory, dirs, files in os.walk(".", followlinks=False):
              for name in dirs + files:
                  path = os.path.join(directory, name)
                  if os.path.islink(path):
                      target = os.path.realpath(path)
                      if os.path.commonpath([root, target]) != root:
                          escaping.append(f"{os.path.relpath(path, '.')} -> {target}")

          if escaping:
              print("FAIL: skill symlinks escape the canonical directory", file=sys.stderr)
              for link in escaping:
                  print(f"  - {link}", file=sys.stderr)
              sys.exit(1)
          print("PASS: no skill symlink escapes config/shared/skills")
          PY
          touch $out
        '';

    dynamic =
      if syncName == null
      then skip "skills-loader-check" "no sync script in config/shared/bin/ yet"
      else let
        syncText = builtins.readFile (binRoot + "/${syncName}");
        configs = pkgs.writeText "tool-configs.json" (builtins.toJSON {
          opencode = builtins.readFile opencodeConfig;
          pi = builtins.readFile piConfig;
        });
      in
        pkgs.runCommand "skills-loader-check" {
          nativeBuildInputs = [python pkgs.bash];
        } ''
          export SYNC_SCRIPT=${pkgs.writeText "sync-skills" syncText}
          export TOOL_CONFIGS=${configs}
          export PI_TRUSTED=${
            if wired.pi
            then "1"
            else "0"
          }
          export OPENBOT_WIRED=${
            if wired.openbot
            then "1"
            else "0"
          }

          # Fixture layout mirrors the real one; HOME isolates the tool dirs.
          # The sync script is expected to find its repo via ../.. and honour
          # DOTFILES_ROOT/HOME overrides (documented in skills.nix).
          mkdir -p "$TMPDIR/skills-fixture/repo/config/shared/bin"
          python - <<'PY'
          import glob, hashlib, json, os, subprocess, sys

          root = os.path.join(os.environ["TMPDIR"], "skills-fixture")
          repo = os.path.join(root, "repo")
          home = os.path.join(root, "home")
          skills = os.path.join(repo, "config", "shared", "skills")
          bindir = os.path.join(repo, "config", "shared", "bin")
          os.makedirs(skills, exist_ok=True)
          os.makedirs(bindir, exist_ok=True)
          os.makedirs(home, exist_ok=True)

          with open(os.environ["TOOL_CONFIGS"]) as handle:
              configs = json.load(handle)
          config_paths = {
              "opencode": os.path.join(home, ".config", "opencode", "opencode.json"),
              "pi": os.path.join(home, ".pi", "agent", "settings.json"),
          }
          for key, path in config_paths.items():
              os.makedirs(os.path.dirname(path), exist_ok=True)
              with open(path, "w") as handle:
                  handle.write(configs[key])

          for slug in ("alpha", "beta", "newly-added-skill"):
              directory = os.path.join(skills, slug)
              os.makedirs(directory, exist_ok=True)
              with open(os.path.join(directory, "SKILL.md"), "w") as handle:
                  handle.write(f"---\nname: {slug}\ndescription: Fixture skill {slug}.\n---\n\n# {slug}\n")

          script = os.path.join(bindir, "sync-skills")
          with open(os.environ["SYNC_SCRIPT"]) as source, open(script, "w") as target:
              target.write(source.read())
          os.chmod(script, 0o755)

          digest = lambda path: hashlib.sha256(open(path, "rb").read()).hexdigest()
          before = {key: digest(path) for key, path in config_paths.items()}

          env = dict(os.environ, HOME=home, DOTFILES_ROOT=repo)
          try:
              result = subprocess.run([script], env=env, capture_output=True, text=True)
          except OSError:
              result = None
          if result is None or result.returncode != 0:
              result = subprocess.run(["bash", script], env=env, capture_output=True, text=True)
          if result.returncode != 0:
              print("FAIL: sync script did not run cleanly", file=sys.stderr)
              print(result.stdout, file=sys.stderr)
              print(result.stderr, file=sys.stderr)
              sys.exit(1)

          slug = "newly-added-skill"
          found = glob.glob(os.path.join(home, "**", slug, "SKILL.md"), recursive=True, include_hidden=True)
          found += glob.glob(os.path.join(repo, "**", slug, "SKILL.md"), recursive=True, include_hidden=True)
          consumers = {
              "opencode": any(".config/opencode/" in p or "/.opencode/" in p for p in found),
              "pi": any("/.pi/" in p for p in found) or os.environ.get("PI_TRUSTED") == "1",
              "openbot": os.environ.get("OPENBOT_WIRED") == "1" or any(
                  marker in p
                  for p in found
                  for marker in ("/.agents/skills/", "/.claude/skills/", "/.config/openbot/skills/", "/OpenBot/")
              ),
          }
          problems = [f"{name} does not see the new skill" for name, seen in consumers.items() if not seen]
          for key, path in config_paths.items():
              if digest(path) != before[key]:
                  problems.append(f"{key} config changed when a skill was added")

          if problems:
              print("FAIL: dynamic skill pickup", file=sys.stderr)
              for problem in problems:
                  print(f"  - {problem}", file=sys.stderr)
              sys.exit(1)
          print("PASS: new skill visible to opencode, pi and openbot without config edits")
          PY
          touch $out
        '';
  in {
    # Pure derivations: no NixOS closure build, so they run on any system the
    # pinned nixpkgs still supports (x86_64-darwin was dropped in 26.11).
    checks = lib.optionalAttrs (system != "x86_64-darwin") {
      skills-wiring = wiring;
      skills-frontmatter = frontmatter;
      skills-secrets = secrets;
      skills-symlinks = symlinks;
      skills-loader = dynamic;
    };
  };
}
