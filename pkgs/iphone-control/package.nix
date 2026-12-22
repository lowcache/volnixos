{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  cmake,
  installShellFiles,
  openssl,
  cacert,
  bashInteractive,
  fish,
  stdenv,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "iphone-control";
  version = "0.5.3";

  src = fetchFromGitHub {
    owner = "derrors";
    repo = "iphone-control";
    tag = "v${finalAttrs.version}";
    hash = "sha256-iM1f98P2S8SuvvaTucg+8vmwfHAmqtfm2Lppvg3r6Bc=";
  };

  cargoHash = "sha256-FE4AigFrXzGeQ9+YYLQLP9dpxSRCBQBUIidH6bhtq1c=";

  nativeBuildInputs = [
    pkg-config
    cmake
    installShellFiles
  ];
  buildInputs = [ openssl ];
  # Tests: reqwest clients load system roots (cacert's hook); the completion test
  # needs bash's `complete` builtin and exercises fish when present.
  nativeCheckInputs = [
    cacert
    bashInteractive
    fish
  ];

  cargoBuildFlags = [
    "-p"
    "iphone-control"
  ];
  cargoTestFlags = finalAttrs.cargoBuildFlags;

  postInstall = ''
    install -Dm644 -t $out/share/doc/iphone-control LICENSE THIRD_PARTY.md
    for d in vendor/*/; do
      for f in "$d"LICENSE*; do
        [ -e "$f" ] && install -Dm644 "$f" "$out/share/doc/iphone-control/vendor/$(basename "$d")/$(basename "$f")"
      done
    done
  ''
  # Unset IPHONE_CONTROL_LANG means Chinese descriptions.
  + lib.optionalString (stdenv.buildPlatform.canExecute stdenv.hostPlatform) ''
    export IPHONE_CONTROL_LANG=en
    installShellCompletion --cmd iphone-control \
      --bash <($out/bin/iphone-control completions bash) \
      --fish <($out/bin/iphone-control completions fish) \
      --zsh <($out/bin/iphone-control completions zsh)
  '';

  meta = {
    description = "Control a USB-connected iPhone from Linux and expose it to AI agents as MCP tools";
    homepage = "https://github.com/derrors/iphone-control";
    changelog = "https://github.com/derrors/iphone-control/blob/v${finalAttrs.version}/CHANGELOG.md";
    # Own code MIT; vendored Impactor/apple-codesign MPL-2.0; rmcp Apache-2.0 (THIRD_PARTY.md).
    license = with lib.licenses; [
      mit
      mpl20
      asl20
    ];
    mainProgram = "iphone-control";
    platforms = lib.platforms.linux;
  };
})
