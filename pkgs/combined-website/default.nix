{
  lib,
  stdenv,
  runCommand,
  formats,
  python3Packages,
  channels,
  nixpkgsUnstableVersion,
}:

let
  inherit (stdenv.hostPlatform)
    system
    ;

  channelsInfo = lib.listToAttrs (
    map (
      channel:
      let
        # Evaluate a bare NixOS system for some of its metadata.
        # This gives us the `distroName` value.
        nixos = (channel.legacyPackages.${system}.nixos { });
        info = {
          distro = nixos.config.system.nixos.distroName;
          release =
            if nixos.config.system.nixos.release == nixpkgsUnstableVersion then
              "unstable"
            else
              nixos.config.system.nixos.release;
          name = "${info.distro} ${info.release}";
          dir = lib.concatStringsSep "-" [
            (lib.toLower (lib.replaceStrings [ "-" "_" ] [ "" "" ] info.distro))
            info.release
          ];
        };
      in
      {
        name = info.dir;
        value = {
          docs =
            # 9ebed2c8ea6d93b9279b835a20b604c58394f1de, before 24.11, made `htmlDocs` contents systems-indexed.
            if lib.isDerivation channel.htmlDocs.nixosManual then
              channel.htmlDocs
            else
              (lib.mapAttrs (_: v: v.${system}) channel.htmlDocs);
          inherit
            info
            ;
        };
      }
    ) channels
  );

  mkdocsConfig = (formats.yaml { }).generate "mkdocs.yml" {
    site_name = "CTRL-OS Manuals";
    site_description = "Manuals for the Cyberus Technology Resilient Linux Releases";
    site_author = "Cyberus Technology GmbH";
    site_url = "https://manuals.ctrl-os.com";
    theme = {
      name = "material";
      logo = "assets/logo-white.svg";
      favicon = "assets/favicon.ico";
      palette = [
        {
          scheme = "default";
          toggle = {
            icon = "material/brightness-7";
            name = "Switch to dark mode";
          };
        }
        {
          scheme = "slate";
          toggle = {
            icon = "material/brightness-4";
            name = "Switch to light mode";
          };
        }
      ];
      features = [
        "navigation.instant"
        "navigation.tracking"
        "navigation.tabs"
        "navigation.tabs.sticky"
        "navigation.sections"
        "navigation.expand"
        "navigation.top"
        "search.highlight"
        "search.share"
        "search.suggest"
        "content.code.copy"
        "content.code.select"
        "content.tooltips"
        "toc.integrate "
      ];
    };
    extra.social = [
      {
        icon = "material/web";
        link = "https://cyberus-technology.de";
        name = "Cyberus Technology";
      }
      {
        icon = "fontawesome/brands/github";
        link = "https://github.com/cyberus-technology/CTRL-OS";
        name = "GitHub";
      }
      {
        icon = "simple/matrix";
        link = "https://matrix.to/#/#ctrl-os:cyberus-technology.de";
        name = "Matrix Chat";
      }
    ];
    extra_css = [
      "stylesheets/custom.css"
    ];
    docs_dir = "docs";
    nav = [
      {
        Home = "index.md";
      }
      {
        "CTRL-OS Nixpkgs Manuals" = [
          { "" = "manual.md"; }
        ]
        ++ (lib.mapAttrsToList (_: channel: {
          "${channel.info.name}" = "${channel.info.dir}/nixpkgs/manual.html";
        }) channelsInfo);
      }
      {
        "CTRL-OS Manuals" = [
          { "" = "ctrl-os-manual.md"; }
        ]
        ++ (lib.concatLists (
          lib.mapAttrsToList (_: channel: [
            { "${channel.info.name} Manual" = "${channel.info.dir}/nixos/index.html"; }
            { "${channel.info.name} Options" = "${channel.info.dir}/nixos/options.html"; }
          ]) channelsInfo
        ));
      }
      { "Legal Notice" = "https://cyberus-technology.de/en/legal-notice"; }
    ];
  };
in
runCommand "manualWebsite"
  {
    src = ../../docs;
    nativeBuildInputs = with python3Packages; [
      mkdocs
      mkdocs-material
      mkdocs-material-extensions
    ];
  }
  ''
    mkdir -p $out
    cp -vr --no-preserve=mode,ownership "$src" docs
    cp -v ${mkdocsConfig} mkdocs.yml

    ${lib.concatMapStringsSep "\n" (channel: ''
      (
      printf '\nCopying manual for:\n'
      printf ' - %s\n' ${lib.escapeShellArgs (lib.mapAttrsToList (k: v: "${k}: ${v}") channel.info)}
      ${
        # Import current manual's info in the scope for the shell.
        lib.toShellVars channel.info
      }
      MANUAL_PATH="docs/$dir"
      mkdir -p $MANUAL_PATH
      mkdir -p $MANUAL_PATH/nixpkgs
      mkdir -p $MANUAL_PATH/nixos
      cp -vR --no-preserve=mode,ownership ${channel.docs.nixpkgsManual}/share/doc/nixpkgs/manual.html $MANUAL_PATH/nixpkgs/
      cp -vR --no-preserve=mode,ownership ${channel.docs.nixpkgsManual}/share/doc/nixpkgs/*.js $MANUAL_PATH/nixpkgs/
      cp -vR --no-preserve=mode,ownership ${channel.docs.nixpkgsManual}/share/doc/nixpkgs/*.css $MANUAL_PATH/nixpkgs/
      cp -vR --no-preserve=mode,ownership ${channel.docs.nixosManual}/share/doc/nixos/*.html $MANUAL_PATH/nixos/
      cp -vR --no-preserve=mode,ownership ${channel.docs.nixosManual}/share/doc/nixos/*.js $MANUAL_PATH/nixos/
      cp -vR --no-preserve=mode,ownership ${channel.docs.nixosManual}/share/doc/nixos/*.css $MANUAL_PATH/nixos/
      )
    '') (lib.attrValues channelsInfo)}

    mkdocs build -f ./mkdocs.yml -s -d "$out"
  ''
