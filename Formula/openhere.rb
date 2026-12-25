class Openhere < Formula
  desc "Modern macOS Finder launcher for terminals, editors, and CLI AI agents"
  homepage "https://github.com/frankyhwang/OpenHere"
  url "https://github.com/frankyhwang/OpenHere/archive/refs/tags/v0.2.0.tar.gz"
  sha256 "0babdfbd6039815f346c01681c67029a2b6353eb74aade38a01232950cc57502"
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
