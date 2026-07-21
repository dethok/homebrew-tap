class Tokenburn < Formula
  desc "Native macOS menu bar app for Claude Code / Codex usage limits and cost tracking"
  homepage "https://github.com/dethok/tokenburn"
  url "https://github.com/dethok/tokenburn/archive/refs/tags/v1.0.0.tar.gz"
  sha256 "52bcd52914f092ae0d5a937356c4bc9e381487f2272a3633a428c435578c14e4"
  license "MIT"

  depends_on xcode: :build
  depends_on macos: :sonoma

  def install
    # Homebrew's own build sandbox wraps this `system` call; SwiftPM separately sandboxes its
    # manifest-compilation step, and nested sandbox_apply calls are rejected by the kernel.
    # --disable-sandbox turns off SwiftPM's inner sandbox, relying on Homebrew's outer one instead.
    system "swift", "build", "--disable-sandbox", "-c", "release"

    app = prefix/"TokenBurn.app"
    (app/"Contents/MacOS").mkpath
    cp ".build/release/TokenBurn", app/"Contents/MacOS/TokenBurn"
    (app/"Contents/Info.plist").write <<~PLIST
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
      <plist version="1.0">
      <dict>
          <key>CFBundleExecutable</key>
          <string>TokenBurn</string>
          <key>CFBundleIdentifier</key>
          <string>com.dethok.tokenburn</string>
          <key>CFBundleName</key>
          <string>TokenBurn</string>
          <key>CFBundlePackageType</key>
          <string>APPL</string>
          <key>CFBundleShortVersionString</key>
          <string>#{version}</string>
          <key>CFBundleVersion</key>
          <string>1</string>
          <key>LSMinimumSystemVersion</key>
          <string>14.0</string>
          <key>LSUIElement</key>
          <true/>
      </dict>
      </plist>
    PLIST
    system "codesign", "--force", "--deep", "--sign", "-", app

    # `tokenburn` on PATH launches the installed .app's executable directly (it's a menu-bar-only
    # app - LSUIElement - so there's no Dock/Finder affordance without this or a manual symlink;
    # see caveats).
    (bin/"tokenburn").write <<~SH
      #!/bin/bash
      exec "#{opt_prefix}/TokenBurn.app/Contents/MacOS/TokenBurn" "$@"
    SH
  end

  def caveats
    <<~EOS
      TokenBurn is a menu bar app (no Dock icon, LSUIElement). Launch it with:
        tokenburn

      To make it show up in Spotlight/Launchpad and enable "Launch at Login" from a stable path,
      symlink the bundle into /Applications:
        ln -s "#{opt_prefix}/TokenBurn.app" /Applications/TokenBurn.app
    EOS
  end

  test do
    assert_match "PASS", shell_output("#{bin}/tokenburn --selftest")
  end
end
