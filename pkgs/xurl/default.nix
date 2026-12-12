{
  lib,
  fetchurl,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "xurl";
  version = "1.3.4";

  src = fetchurl {
    url = "https://github.com/xdevplatform/xurl/releases/download/v${finalAttrs.version}/xurl_Linux_x86_64.tar.gz";
    hash = "sha256-kwuT5J1GZkuHIPvas9FnBWQbqMDCMrL3K3Oc5jX1fkM=";
  };

  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 xurl "$out/bin/xurl"
    runHook postInstall
  '';

  meta = {
    description = "Auth-enabled curl-like CLI for the X API";
    homepage = "https://github.com/xdevplatform/xurl";
    license = lib.licenses.mit;
    mainProgram = "xurl";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
