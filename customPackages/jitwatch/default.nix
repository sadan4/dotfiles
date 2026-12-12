{
  lib,
  stdenvNoCC,
  fetchurl,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  jdk21,
  gtk3,
  glib,
  pango,
  cairo,
  atk,
  gdk-pixbuf,
  fontconfig,
  freetype,
  libGL,
  libx11,
  libxtst,
  libxxf86vm,
}:

let
  jdk = jdk21;

  # dlopened
  runtimeLibs = [
    gtk3
    glib
    pango
    cairo
    atk
    gdk-pixbuf
    fontconfig
    freetype
    libGL
    libx11
    libxtst
    libxxf86vm
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "jitwatch";
  version = "1.7.0";

  src = fetchurl {
    url = "https://github.com/AdoptOpenJDK/jitwatch/releases/download/${finalAttrs.version}/jitwatch-ui-${finalAttrs.version}-shaded-linux-x64.jar";
    hash = "sha256-VXYw2j2MmxkENG/qNK8DH0cscHPijliyyvSjirkSYG0=";
  };

  dontUnpack = true;

  nativeBuildInputs = [
    makeWrapper
    copyDesktopItems
  ];

  installPhase = ''
    runHook preInstall

    install -Dm644 $src $out/share/jitwatch/jitwatch.jar

    # JavaFX has no Wayland backend; force XWayland via GDK.
    makeWrapper ${jdk}/bin/java $out/bin/jitwatch \
      --add-flags "-jar $out/share/jitwatch/jitwatch.jar" \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs} \
      --prefix XDG_DATA_DIRS : ${gtk3}/share/gsettings-schemas/${gtk3.name} \
      --set-default GDK_BACKEND x11

    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "jitwatch";
      exec = "jitwatch";
      desktopName = "JITWatch";
      comment = "Analyse HotSpot JIT compiler logs";
      categories = [ "Development" "Java" ];
    })
  ];

  meta = {
    description = "Log analyser and visualiser for the HotSpot JIT compiler";
    homepage = "https://github.com/AdoptOpenJDK/jitwatch";
    license = lib.licenses.bsd2;
    sourceProvenance = [ lib.sourceTypes.binaryBytecode lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "jitwatch";
  };
})
