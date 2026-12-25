class Openhere < Formula
  desc "Modern macOS Finder launcher for terminals, editors, and CLI AI agents"
  homepage "https://github.com/frankyhwang/OpenHere"
  url "https://github.com/frankyhwang/OpenHere/archive/refs/tags/v0.2.1.tar.gz"
  sha256 "0ed520e5e1e7dbb80b0b9c571fb8e7f55497cf06082e6cb6bff28681d57cee12"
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
