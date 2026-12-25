class Openhere < Formula
  desc "Modern macOS Finder launcher for terminals, editors, and CLI AI agents"
  homepage "https://github.com/frankyhwang/OpenHere"
  url "https://github.com/frankyhwang/OpenHere/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "02c0f76c705e5c89d6b6d8848fcc0cddba896a1b9f29009996f2845d75b2c8f2"
  license "MIT"

  depends_on :macos

  def install
    system "./Scripts/build.sh", buildpath/"build"
    prefix.install "build/OpenHere.app"
    bin.install "build/bin/openhere"
  end

  def caveats
    <<~EOS
      To register and enable OpenHere in Finder:
        cp -R #{opt_prefix}/OpenHere.app ~/Applications/OpenHere.app
        openhere enable ~/Applications/OpenHere.app

      To add the Finder toolbar icon:
        Finder → View → Customize Toolbar… → drag OpenHere onto the toolbar.

      To open settings:
        openhere settings
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/openhere version")
  end
end
