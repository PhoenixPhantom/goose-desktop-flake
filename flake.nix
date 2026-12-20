{
  description = "Goose Desktop current release via official upstream debian package";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }: let
    system = "x86_64-linux";
    pkgs = import nixpkgs { inherit system; };
  in {
    packages.${system}.default = pkgs.stdenv.mkDerivation rec {
      pname = "goose-desktop";
      version = "1.64.0";

      src = pkgs.fetchurl {
        url = "https://github.com/aaif-goose/goose/releases/download/v${version}/goose_${version}_amd64-vulkan.deb";
        hash = "sha256-WwWeTbyLh0PXdJx3ILNdG3emTFEDxwps2ZmGR0EpIrs=";
      };

      nativeBuildInputs = with pkgs; [
        dpkg
        autoPatchelfHook
        makeWrapper
        wrapGAppsHook3
      ];

      buildInputs = with pkgs; [
        stdenv.cc.cc.lib
        glibc
        zlib
        openssl
        nss
        nspr
        atk
        at-spi2-atk
        libglvnd
        cups
        dbus
        expat
        fontconfig
        freetype
        gdk-pixbuf
        glib
        gtk3
        mesa
        pango
        libdrm
        libxkbcommon
        libgbm
        libx11
        libxcomposite
        libxcursor
        libxdamage
        libxext
        libxfixes
        libxi
        libxrandr
        libxrender
        libxscrnsaver
        libxtst
        libxcb
        alsa-lib
        systemd
      ];

      unpackPhase = ''
        ${pkgs.dpkg}/bin/dpkg-deb --fsys-tarfile $src | ${pkgs.libarchive}/bin/bsdtar -xf -
      '';

      installPhase = ''
        mkdir -p $out/bin $out/opt $out/share

        cp -r usr/lib/goose $out/opt/goose-desktop
        cp -r usr/share/* $out/share/

        substituteInPlace $out/share/applications/goose.desktop \
          --replace-fail "/usr/lib/goose/Goose" "$out/bin/goose-desktop" \
          --replace-fail "Icon=/usr/share/pixmaps/goose.png" "Icon=$out/share/pixmaps/goose.png"

        makeWrapper $out/opt/goose-desktop/Goose $out/bin/goose-desktop \
          --prefix PATH : ${pkgs.lib.makeBinPath [ pkgs.bash pkgs.python3 pkgs.coreutils pkgs.curl ]} \
          --prefix LD_LIBRARY_PATH : ${pkgs.lib.makeLibraryPath [
            pkgs.libglvnd
            pkgs.mesa
            pkgs.stdenv.cc.cc.lib
            pkgs.zlib
          ]} \
          --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations}}"
      '';

      meta = with pkgs.lib; {
        description = "Desktop client for Goose (Upstream prebuilt)";
        homepage = "https://github.com/aaif-goose/goose";
        platforms = [ "x86_64-linux" ];
        license = licenses.asl20;
        mainProgram = "goose-desktop";
      };
    };
    devShells.${system}.default = pkgs.mkShell {
       name = "goose-desktop";
       buildInputs = [ self.packages.${system}.default ];
    };
    overlays = {
       default = final: prev: {
          goose-desktop = self.packages.${system}.default;
       };
    };
  };
}
