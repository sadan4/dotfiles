# Claude Desktop for Linux, from the .deb in Anthropic's apt repository.
#
# The app runs in an FHS environment instead of being patched, because:
#   - it downloads a generic Claude Code binary at runtime and executes it,
#     which needs a dynamic loader at /lib64/ld-linux-*.so;
#   - Cowork looks for UEFI firmware and virtiofsd at fixed /usr paths.
{
  lib,
  stdenv,
  stdenvNoCC,
  buildFHSEnv,
  dpkg,
  fetchurl,
  runCommand,
  writeShellScript,
  OVMF,
  # Ship QEMU and UEFI firmware for Cowork's virtual machine.
  withCowork ? true,
  # Extra flags for the app, e.g. "--password-store=gnome-libsecret".
  commandLineArgs ? "",
}:

let
  pname = "claude-desktop";
  version = "19.56994.1";

  # Both hashes and the version are rewritten by ./update.sh.
  sources = {
    x86_64-linux = {
      debArch = "amd64";
      hash = "sha256-biHfmGlmntU1hb8sbRbouNjwel6ybSWfK9OySQ/oh7A=";
    };
    aarch64-linux = {
      debArch = "arm64";
      hash = "sha256-HUhQPSheQyd3XlyvW0Avjw+nE37PJguhIXSthii4ZCc=";
    };
  };

  inherit (stdenv.hostPlatform) system;
  source = sources.${system} or (throw "claude-desktop: unsupported system ${system}");

  meta = {
    description = "Desktop app for Claude, with Chat, Cowork and Claude Code";
    homepage = "https://claude.com/download";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = lib.attrNames sources;
    mainProgram = "claude-desktop";
  };

  unwrapped = stdenvNoCC.mkDerivation {
    pname = "${pname}-unwrapped";
    inherit version meta;

    src = fetchurl {
      url = "https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_${version}_${source.debArch}.deb";
      inherit (source) hash;
    };

    nativeBuildInputs = [ dpkg ];

    # chrome-sandbox is setuid root, which the store can't represent. Without
    # it Chromium uses its user namespace sandbox.
    unpackPhase = ''
      runHook preUnpack
      dpkg-deb --fsys-tarfile "$src" | tar --extract \
        --no-same-owner --no-same-permissions \
        --exclude=./usr/lib/claude-desktop/chrome-sandbox
      runHook postUnpack
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib" "$out/share"
      cp -r usr/lib/claude-desktop "$out/lib/"
      cp -r usr/share/applications usr/share/icons "$out/share/"
      runHook postInstall
    '';

    # Leave the binaries exactly as shipped.
    dontConfigure = true;
    dontBuild = true;
    dontFixup = true;
  };

  # The app derives the variable store's name by replacing CODE with VARS.
  firmware =
    if stdenv.hostPlatform.isAarch64 then
      {
        code = "AAVMF/AAVMF_CODE.fd";
        vars = "AAVMF/AAVMF_VARS.fd";
      }
    else
      {
        code = "OVMF/OVMF_CODE_4M.fd";
        vars = "OVMF/OVMF_VARS_4M.fd";
      };

  coworkFiles = runCommand "claude-desktop-cowork-files" { } ''
    install -d "$out/libexec" "$out/share/$(dirname ${firmware.code})"
    ln -s ${OVMF.firmware} "$out/share/${firmware.code}"
    ln -s ${OVMF.variables} "$out/share/${firmware.vars}"
    ln -s ${unwrapped}/lib/claude-desktop/resources/virtiofsd "$out/libexec/virtiofsd"
  '';
in
buildFHSEnv {
  inherit pname version meta;

  targetPkgs =
    pkgs:
    (with pkgs; [
      # Electron
      alsa-lib
      at-spi2-core
      cairo
      cups
      dbus
      expat
      fontconfig
      freetype
      gdk-pixbuf
      glib
      gsettings-desktop-schemas
      gtk3
      libdrm
      libgbm
      libGL
      libnotify
      libpulseaudio
      libsecret
      libx11
      libxcb
      libxcomposite
      libxcursor
      libxdamage
      libxext
      libxfixes
      libxi
      libxkbcommon
      libxkbfile
      libxrandr
      libxrender
      libxscrnsaver
      libxshmfence
      libxtst
      nspr
      nss
      pango
      pipewire
      systemdLibs
      util-linux
      vulkan-loader
      wayland
      xdg-utils

      # Claude Code and the tools it calls
      bubblewrap
      cacert
      curl
      git
      openssl
      procps
      ripgrep
      socat
      zlib
    ])
    ++ lib.optionals withCowork [
      pkgs.qemu_kvm
      # Linked by the bundled virtiofsd
      pkgs.libcap_ng
      pkgs.libseccomp
      coworkFiles
    ];

  runScript = writeShellScript "claude-desktop-run" ''
    # A library path inherited from the calling shell would take priority over
    # the environment's own libraries.
    unset LD_LIBRARY_PATH

    # The app narrows its own PATH to fixed system directories, so a browser
    # installed in a user profile can't be found by xdg-open or exo-open.
    # Asking the desktop portal to open links also starts the browser outside
    # this environment.
    export NIXOS_XDG_OPEN_USE_PORTAL=1

    if [[ -n "''${NIXOS_OZONE_WL:-}" && -n "''${WAYLAND_DISPLAY:-}" ]]; then
      set -- --ozone-platform=wayland --enable-wayland-ime=true "$@"
    fi

    exec ${unwrapped}/lib/claude-desktop/claude-desktop ${commandLineArgs} "$@"
  '';

  # Keep running after the launcher or terminal that started it exits.
  dieWithParent = false;

  extraInstallCommands = ''
    mkdir -p "$out/share/applications"
    ln -s ${unwrapped}/share/icons "$out/share/icons"
    substitute ${unwrapped}/share/applications/com.anthropic.Claude.desktop \
      "$out/share/applications/com.anthropic.Claude.desktop" \
      --replace-fail "Exec=claude-desktop" "Exec=$out/bin/claude-desktop"
  '';

  passthru = {
    inherit unwrapped;
    updateScript = ./update.sh;
  };
}
