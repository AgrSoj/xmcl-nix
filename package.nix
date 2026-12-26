{
  lib,
  addDriverRunpath,
  stdenv,
  fetchurl,
  makeWrapper,
  makeDesktopItem,
  autoPatchelfHook,
  electron,
  glfw3-minecraft,
  openal,
  alsa-lib,
  libjack2,
  libpulseaudio,
  pipewire,
  libGL,
  libX11,
  libXcursor,
  libXext,
  libXrandr,
  libXxf86vm,
  udev,
  vulkan-loader,
  nspr,
  nss,
  libgbm,
  copyDesktopItems,
  commandLineArgs ? "",
}: let
  version = "0.77.3";
  sources = let
    base = "https://github.com{version}";
  in {
    x86_64-linux = {
      url = "${base}/xmcl-${version}-x64.tar.xz";
      sha256 = "sha256-B0uEF9cpTT7XLeYY7SFqAtQGB0qzFlVxylrlDYy0F4M=";
    };
    aarch64-linux = {
      url = "${base}/xmcl-${version}-arm64.tar.xz";
      sha256 = "";
    };
  };
  source = sources.${stdenv.hostPlatform.system} or (throw "Unsupported system: ${stdenv.hostPlatform.system}");
  runtimeLibs = [
    (lib.getLib stdenv.cc.cc)
    glfw3-minecraft
    openal
    alsa-lib
    libjack2
    libpulseaudio
    pipewire
    libGL
    libX11
    libXcursor
    libXext
    libXrandr
    libXxf86vm
    udev
    vulkan-loader
  ];
in
  stdenv.mkDerivation rec {
    pname = "xmcl";
    inherit version;

    src = fetchurl {
      url = source.url;
      sha256 = source.sha256;
    };

    nativeBuildInputs = [
      autoPatchelfHook
      makeWrapper
      copyDesktopItems
    ];

    buildInputs =
      electron.buildInputs
      ++ runtimeLibs
      ++ [
        nspr
        nss
        libgbm
      ];

    autoPatchelfIgnoreMissingDeps = [
      "libQt5Core.so.5"
      "libQt5Gui.so.5"
      "libQt5Widgets.so.5"
      "libQt6Core.so.6"
      "libQt6Gui.so.6"
      "libQt6Widgets.so.6"
    ];

    desktopItems = [
      (makeDesktopItem {
        name = pname;
        exec = "${pname} %U";
        desktopName = "X Minecraft Launcher";
        terminal = false;
        icon = pname;
      })
    ];

    installPhase = ''
      runHook preInstall

      mkdir -p $out/bin $out/opt/${pname} $out/share/icons/hicolor
      cp -r ./* $out/opt/${pname}/
      rm -f $out/opt/${pname}/chrome-sandbox

      cp -r ${./assets}/icons/ $out/share/

      makeWrapper $out/opt/${pname}/xmcl $out/bin/${pname} \
        --add-flags "--no-sandbox" \
        --add-flags ${lib.escapeShellArg commandLineArgs} \
        --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}" \
        --prefix LD_LIBRARY_PATH : ${addDriverRunpath.driverLink}/lib:${lib.makeLibraryPath runtimeLibs}

      runHook postInstall
    '';

    meta = {
      description = "X Minecraft Launcher (XMCL)";
      homepage = "https://github.com";
      license = lib.licenses.mit;
      platforms = ["x86_64-linux" "aarch64-linux"];
      maintainers = with lib.maintainers; [
        x45iq
      ];
      sourceProvenance = with lib.sourceTypes; [binaryNativeCode];
      desktopFileName = "${pname}.desktop";
    };
  }


