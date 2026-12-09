class Cumaru < Formula
  desc "Context-oriented knowledge framework for AI-assisted work"
  homepage "https://github.com/rntgspr/cumaru"
  license "MIT"

  FP16_FLAGS = %w[fphp asimdhp].freeze

  # Report whether every Linux ARM64 core advertises FP16 (fphp and asimdhp).
  # Any doubt (no /proc/cpuinfo, no Features line, a core without both flags,
  # or a read error) answers false, so the formula falls back to the baseline.
  def self.linux_arm64_fp16?
    return false unless OS.linux?
    return false unless Hardware::CPU.arm?

    features = File.read("/proc/cpuinfo").scan(/^Features\s*:\s*(.*)$/).flatten
    return false if features.empty?

    features.all? { |flags| (FP16_FLAGS - flags.split).empty? }
  rescue
    false
  end

  on_macos do
    on_arm do
      url "https://github.com/rntgspr/cumaru/releases/download/0.15.8/cumaru-aarch64-apple-darwin", using: :nounzip
      sha256 "b3449ce15bdae8b2ff92dcc81edce5d62d3ee59c62589db00084cc1649d4b197"
    end
    on_intel do
      url "https://github.com/rntgspr/cumaru/releases/download/0.15.8/cumaru-x86_64-apple-darwin", using: :nounzip
      sha256 "e3214bad774562049aacd87adae8241a6cd5cb888eadf358874d0a3afe91ee7e"
    end
  end

  on_linux do
    depends_on "curl"
    depends_on "git"

    # Pick the artifact on the installing host, before the download.
    on_arm do
      if linux_arm64_fp16?
        url "https://github.com/rntgspr/cumaru/releases/download/0.15.8/cumaru-aarch64-unknown-linux-musl-fp16", using: :nounzip
        sha256 "5bd472bbbda35e1f3da938812fddf774361156dfc87bada3b25d0247980c2e71"
      else
        url "https://github.com/rntgspr/cumaru/releases/download/0.15.8/cumaru-aarch64-unknown-linux-musl", using: :nounzip
        sha256 "77056803c99543a1a4a5da7a93494e45ca088b838a75332ce16e7450a2df7a47"
      end
    end
    on_intel do
      url "https://github.com/rntgspr/cumaru/releases/download/0.15.8/cumaru-x86_64-unknown-linux-musl", using: :nounzip
      sha256 "043b79377b38dbc60a853e78cbdd5757b436b1550e60cae1cc3068d4bb98f412"
    end
  end

  # Install only the verified executable and block the unmanaged global installer.
  def install
    libexec.install Dir["cumaru-*"].fetch(0) => "cumaru"
    chmod 0755, libexec/"cumaru"
    (bin/"cumaru").write <<~EOS
      #!/bin/bash
      # Homebrew owns this binary; never run the unmanaged /usr/local/bin installer.
      command="$1"
      [[ "$command" == -- ]] && command="$2"
      if [[ "$command" == upgrade && " $* " != *" --check "* && " $* " != *" --help "* && " $* " != *" -h "* ]]; then
        echo "cumaru upgrade: managed by Homebrew; run brew upgrade rntgspr/tap/cumaru" >&2
        exit 1
      fi
      exec "#{libexec}/cumaru" "$@"
    EOS
  end

  # Explain package ownership and the optional user-owned model cache.
  def caveats
    <<~EOS
      Use brew upgrade rntgspr/tap/cumaru for this installation.
      Bare cumaru upgrade is blocked; cumaru upgrade --check remains read-only.
      Models are optional and installed only by an explicit cumaru model push.
      Brew uninstall leaves ~/.cumaru models and project knowledge untouched.
    EOS
  end

  # Exercise offline ranking and ensure self-upgrade cannot escape the managed keg.
  test do
    assert_equal "cumaru #{version}\n", shell_output("#{bin}/cumaru --version")
    assert_match "context", shell_output("#{bin}/cumaru help")
    assert_match "managed by Homebrew", shell_output("#{bin}/cumaru upgrade 2>&1", 1)

    (testpath/"home").mkpath
    (testpath/".cumaru/eggs.md").write "# Egg recipes\n\nBoil eggs for six minutes.\n"
    with_env(HOME: (testpath/"home").to_s) do
      output = shell_output("#{bin}/cumaru context 'look for egg recipes' 2>/dev/null")
      assert_match(/^eggs\.md:\d+,\d+\t\d+\.\d{2}\n$/, output)
      refute_path_exists testpath/"home/.cumaru"
    end
  end
end
