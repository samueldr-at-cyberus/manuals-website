{
  inputs,
  runCommand,
  formats,
  python3Packages,
}:

let
  release-24-05 = "${inputs.ctrl-os24-05.lib.trivial.release}";
  release-dir-24-05 = "ctrl-os-${release-24-05}";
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
          { "CTRL-OS ${release-24-05}" = "${release-dir-24-05}/nixpkgs/manual.html"; }
        ];
      }
      {
        "CTRL-OS Manuals" = [
          { "" = "ctrl-os-manual.md"; }
          { "CTRL-OS ${release-24-05} Manual" = "${release-dir-24-05}/nixos/index.html"; }
          { "CTRL-OS ${release-24-05} Options" = "${release-dir-24-05}/nixos/options.html"; }
        ];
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
    MANUAL_PATH=docs/${release-dir-24-05}
    mkdir -p $MANUAL_PATH
    mkdir -p $MANUAL_PATH/nixpkgs
    mkdir -p $MANUAL_PATH/nixos
    cp -vR --no-preserve=mode,ownership ${inputs.ctrl-os24-05.htmlDocs.nixpkgsManual}/share/doc/nixpkgs/manual.html $MANUAL_PATH/nixpkgs/
    cp -vR --no-preserve=mode,ownership ${inputs.ctrl-os24-05.htmlDocs.nixpkgsManual}/share/doc/nixpkgs/*.js $MANUAL_PATH/nixpkgs/
    cp -vR --no-preserve=mode,ownership ${inputs.ctrl-os24-05.htmlDocs.nixpkgsManual}/share/doc/nixpkgs/*.css $MANUAL_PATH/nixpkgs/
    cp -vR --no-preserve=mode,ownership ${inputs.ctrl-os24-05.htmlDocs.nixosManual}/share/doc/nixos/*.html $MANUAL_PATH/nixos/
    cp -vR --no-preserve=mode,ownership ${inputs.ctrl-os24-05.htmlDocs.nixosManual}/share/doc/nixos/*.js $MANUAL_PATH/nixos/
    cp -vR --no-preserve=mode,ownership ${inputs.ctrl-os24-05.htmlDocs.nixosManual}/share/doc/nixos/*.css $MANUAL_PATH/nixos/

    mkdocs build -f ./mkdocs.yml -s -d "$out"
  ''
