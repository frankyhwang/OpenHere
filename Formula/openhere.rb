class Openhere < Formula
  desc "Modern macOS Finder launcher for terminals, editors, and CLI AI agents"
  homepage "https://github.com/frankyhwang/OpenHere"
  url "https://github.com/frankyhwang/OpenHere/archive/refs/tags/v0.2.5.tar.gz"
  sha256 "ccf313c01440f59ea69f1cb38a827b0911d7eebfb1665501357524ed81287b5c"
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
