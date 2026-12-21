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
        libarchive
        autoPatchelfHook
        makeWrapper
        asar
        jq
      ];

      buildInputs = with pkgs; [
        stdenv.cc.cc.lib
        nss
        nspr
        cups
        dbus
        expat
        gdk-pixbuf
        glib
        gtk3
        pango
        libdrm
        libxkbcommon
        libgbm
        libx11
        libxcomposite
        libxdamage
        libxext
        libxfixes
        libxrandr
        libxcb
        alsa-lib
        systemd
        cairo
        vulkan-loader
        libGL
        libxshmfence
        libxkbfile
        at-spi2-core
      ];

      runtimeDependencies = with pkgs; [
        pciutils
        libpulseaudio
        pipewire
        libsecret
        libnotify
      ];

      appendRunpaths = [
        "${pkgs.lib.getLib pkgs.libGL}/lib"
        "${pkgs.lib.getLib pkgs.vulkan-loader}/lib"
        "${pkgs.addDriverRunpath.driverLink}/lib"
      ];

      unpackPhase = ''
        runHook preUnpack
        ${pkgs.dpkg}/bin/dpkg-deb --fsys-tarfile $src | ${pkgs.libarchive}/bin/bsdtar -xf -
        runHook postUnpack
      '';

      installPhase = ''
        runHook preInstall
        mkdir -p $out/bin $out/opt $out/share

        cp -r usr/lib/goose $out/opt/goose-desktop
        resourcesDir="$out/opt/goose-desktop/resources"
        asar extract "$resourcesDir/app.asar" app-unpacked
        cp ${./wayland-fix.cjs} app-unpacked/wayland-fix.cjs
        jq '._origMain = (.main // "index.js") | .main = "wayland-fix.cjs"' \
          app-unpacked/package.json > app-unpacked/package.json.tmp
        mv app-unpacked/package.json.tmp app-unpacked/package.json

        if [ -d "$resourcesDir/app.asar.unpacked" ]; then
          asar pack app-unpacked "$resourcesDir/app.asar" --unpack "{*.node,*.so,*.so.*}"
        else
          asar pack app-unpacked "$resourcesDir/app.asar"
        fi
        rm -rf app-unpacked

        cp -r usr/share/{applications,pixmaps} $out/share/

        substituteInPlace $out/share/applications/goose.desktop \
          --replace-fail "/usr/lib/goose/Goose" "$out/bin/goose-desktop" \
          --replace-fail "Icon=/usr/share/pixmaps/goose.png" "Icon=$out/share/pixmaps/goose.png"

        makeWrapper $out/opt/goose-desktop/Goose $out/bin/goose-desktop \
          --suffix PATH : ${pkgs.lib.makeBinPath [ pkgs.python3 pkgs.curl pkgs.uv pkgs.nodejs ]} \
          --prefix VK_ADD_DRIVER_FILES : "${pkgs.addDriverRunpath.driverLink}/share/vulkan/icd.d" \
          --add-flags "\''${WAYLAND_DISPLAY:+--ozone-platform=wayland}"
         runHook postInstall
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
       packages = [ self.packages.${system}.default ];
    };
    overlays = {
       default = final: prev: {
          goose-desktop = self.packages.${prev.stdenv.hostPlatform.system}.default;
       };
    };
  };
}
