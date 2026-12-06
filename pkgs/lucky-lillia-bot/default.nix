{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  makeWrapper,
  nodejs_24,
  unzip,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lucky-lillia-bot";
  version = "9.0.12";

  # The platform-independent release includes the JS dependencies and WebUI.
  # Run it with Nix's Node.js instead of the CLI's runtime downloader.
  src = fetchurl {
    url = "https://github.com/LuckyLilliaDev/LuckyLilliaBot/releases/download/v${finalAttrs.version}/LuckyLillia.zip";
    hash = "sha256-s92rz2YfPdl8lygLCcpcPv5a8GuOdOGNtSPnvq2QRCU=";
  };

  nativeBuildInputs = [
    makeWrapper
    unzip
  ];
  sourceRoot = "source";
  unpackPhase = ''
    runHook preUnpack
    unzip -q "$src" -d source
    runHook postUnpack
  '';
  dontBuild = true;

  # The upstream updater replaces program files. Keep updates managed by Nix,
  # while allowing plugins and their configuration to live in writable data/.
  postPatch = ''
    # The shared chunk's name changes between releases.
    updaterFile=$(grep -lF 'async function updateBlocker(installDir, options = {}) {' chunks/*.js)
    substituteInPlace "$updaterFile" \
      --replace-fail 'async function updateBlocker(installDir, options = {}) {' \
        'async function updateBlocker(installDir, options = {}) { return "This installation is managed by Nix; update the Nix package instead.";'
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/share/lucky-lillia-bot"
    cp -r ./* "$out/share/lucky-lillia-bot/"
    makeWrapper ${lib.getExe nodejs_24} "$out/bin/llbot" \
      --add-flags "--enable-source-maps $out/share/lucky-lillia-bot/llbot.js" \
      --set LLBOT_CONTAINER 0 \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ stdenv.cc.cc.lib ]}

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Lucky Lillia Bot headless chat bot framework with WebUI";
    homepage = "https://github.com/LuckyLilliaDev/LuckyLilliaBot";
    license = lib.licenses.gpl2Only;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    mainProgram = "llbot";
    sourceProvenance = [ lib.sourceTypes.binaryBytecode ];
  };
})
