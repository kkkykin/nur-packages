{
  lib,
  fetchurl,
  stdenvNoCC,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "hubproxy";
  version = "1.2.6";

  src = fetchurl {
    url = "https://github.com/sky22333/hubproxy/releases/download/v${finalAttrs.version}/hubproxy-linux-amd64.tar.gz";
    hash = "sha256-exzUTj/gHeuVP9ic2rddQggpA3G9JRxzFO2KE5wQ7hE=";
  };

  dontBuild = true;
  dontUnpack = false;

  installPhase = ''
    runHook preInstall

    install -Dm755 hubproxy $out/bin/hubproxy

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = with lib; {
    description = "Docker and GitHub acceleration proxy server";
    homepage = "https://github.com/sky22333/hubproxy";
    license = licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "hubproxy";
  };
})
