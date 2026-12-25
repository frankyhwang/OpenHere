class Openhere < Formula
  desc "Modern macOS Finder launcher for terminals, editors, and CLI AI agents"
  homepage "https://github.com/frankyhwang/OpenHere"
  url "https://github.com/frankyhwang/OpenHere/archive/refs/tags/v0.2.3.tar.gz"
  sha256 "b693616e45e2617a2e9c52ccc894d7897544d70d37698a2e814a2ef9c6c69184"
  license "MIT"

  depends_on :macos

  def install
    system "./Scripts/build.sh", buildpath/"build"
    prefix.install "build/OpenHere.app"
    bin.install "build/bin/openhere"
  end

  def caveats
    <<~EOS
      To install OpenHere.app into ~/Applications and enable the Finder extension:
        openhere enable

      To add the Finder toolbar button:
        Finder → View → Customize Toolbar… → drag OpenHere onto the toolbar.

      To upgrade later:
        brew update && brew upgrade openhere && openhere enable

      Before uninstalling:
        openhere disable && brew uninstall openhere
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/openhere version")
  end
end
