{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  wrapGAppsHook3,
  glib-networking,
  gtk3,
  webkitgtk_4_1,
  libsoup_3,
  libayatana-appindicator,
}:
stdenv.mkDerivation rec {
  pname = "lumo";
  version = "0.5.11";

  src = fetchurl {
    url = "https://lumo.protondownload.com/linux/${version}/Lumo_${version}_amd64.deb";
    hash = "sha256-BuH2+BFeqI1419UZwTr3/apKb4fZfq++jGeBoUmgG+A=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    wrapGAppsHook3
  ];

  buildInputs = [
    glib-networking
    gtk3
    webkitgtk_4_1
    libsoup_3
  ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r usr/* $out
    substituteInPlace $out/share/applications/lumo.desktop \
      --replace-fail 'Exec=lumo-desktop' "Exec=$out/bin/lumo-desktop"
    runHook postInstall
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [libayatana-appindicator]}
    )
  '';

  meta = {
    homepage = "https://lumo.proton.me";
    description = "Proton's privacy-first AI assistant";
    license = lib.licenses.gpl3Only;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    maintainers = [];
    platforms = ["x86_64-linux"];
    mainProgram = "lumo-desktop";
  };
}
