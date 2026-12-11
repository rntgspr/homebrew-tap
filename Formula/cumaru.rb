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
      url "https://github.com/rntgspr/cumaru/releases/download/0.16.0/cumaru-aarch64-apple-darwin", using: :nounzip
      sha256 "429ceeea966e37d169d15de5a5dd5eed123a686337a30ba847a094152459e617"
    end
    on_intel do
      url "https://github.com/rntgspr/cumaru/releases/download/0.16.0/cumaru-x86_64-apple-darwin", using: :nounzip
      sha256 "227755725dd8a85179abe10392b9955e5deee8279fedabd9386a357251bc96df"
    end
  end

  on_linux do
    depends_on "curl"
    depends_on "git"

    # Pick the artifact on the installing host, before the download.
    on_arm do
      if linux_arm64_fp16?
        url "https://github.com/rntgspr/cumaru/releases/download/0.16.0/cumaru-aarch64-unknown-linux-musl-fp16", using: :nounzip
        sha256 "c2d94f4d1eb6c96b62a1a1edfdcac539360e7eb9ce621e0ab4bc5c81394d8ec8"
      else
        url "https://github.com/rntgspr/cumaru/releases/download/0.16.0/cumaru-aarch64-unknown-linux-musl", using: :nounzip
        sha256 "27d8593cfde39b73dd43fb1a5f7e4f9513620cb10c5fa32de530ee4c63497407"
      end
    end
    on_intel do
      url "https://github.com/rntgspr/cumaru/releases/download/0.16.0/cumaru-x86_64-unknown-linux-musl", using: :nounzip
      sha256 "5bec7e77653b96455f4b6fc21fcf371aeef373356a96adab784488970635afad"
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
