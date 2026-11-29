{
  # Pinned to claude-code 2.1.317 via the vendored manifest. tweakcc stays
  # 4.4.0; its bundled prompt data ends at 2.1.296, so prompts-2.1.317.json
  # is vendored beside the manifest and installed from there. Re-pin when a
  # tweakcc release bundles prompt data for a newer claude-code.
  claude-code,
  tweakcc,
  lib,
}:
let
  pinnedClaudeCode = claude-code.override {
    manifest = lib.importJSON ./manifest-2.1.317.zst.json;
  };
in
pinnedClaudeCode.overrideAttrs (old: {
  pname = "claude-code-tweaked";
  nativeBuildInputs = old.nativeBuildInputs ++ [ tweakcc ];
  # 2.1.317 ships the binary uncompressed (manifest binary: "claude",
  # not "claude.zst"), so the base package's unzstd step is replaced
  # with a plain copy. The rest of installPhase is kept byte-identical.
  installPhase =
    lib.replaceStrings [ "unzstd -q $src -o $out/bin/claude" ] [ "cp $src $out/bin/claude" ]
      old.installPhase;
  # postInstall, not later: tweakcc's LIEF parser segfaults on autoPatchelf's rewritten ELF.
  # The prompt data is vendored beside the manifest (see header), so this
  # step works for any pinned version whose data file has been vendored.
  postInstall = (old.postInstall or "") + ''
    export HOME=$TMPDIR TWEAKCC_CONFIG_DIR=$TMPDIR/tweakcc
    cp -r ${./tweakcc} $TWEAKCC_CONFIG_DIR
    chmod -R u+w $TWEAKCC_CONFIG_DIR
    install -Dm644 ${./prompts-2.1.317.json} \
      $TWEAKCC_CONFIG_DIR/prompt-data-cache/prompts-${old.version}.json
    TWEAKCC_CC_INSTALLATION_PATH=$out/bin/.claude-wrapped tweakcc --apply --yes
  '';
})
