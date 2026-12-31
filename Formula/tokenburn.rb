class Tokenburn < Formula
  desc "Native macOS menu bar app for Claude Code / Codex usage limits and cost tracking"
  homepage "https://github.com/dethok/tokenburn"
  url "https://github.com/dethok/tokenburn/archive/refs/tags/v1.1.2.tar.gz"
  sha256 "db1988996f2ed1964ffdca771256519410e6c80061f82d98b872d0caa7699693"
  license "MIT"

  depends_on macos: :sequoia

  def install
    swift = Utils.safe_popen_read("swift", "--version")[/Swift version (\d+\.\d+)/, 1]
    if swift.nil? || Version.new(swift) < Version.new("6.2")
      odie "TokenBurn needs Swift 6.2 or later. On macOS 26 or later, run xcode-select --install or update the Command Line Tools in Software Update. On macOS 15, move Xcode 26.3 from https://developer.apple.com/download/all to Applications, open it once, then run sudo xcode-select -s /Applications/Xcode.app"
    end

    # Homebrew prefers the Command Line Tools' SDK, which can be older than the selected Xcode's Swift; use the SDK that comes with it.
    ENV["SDKROOT"] = Utils.safe_popen_read("/usr/bin/xcrun", "--sdk", "macosx", "--show-sdk-path").chomp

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

    # No arguments: open the app detached, so closing the terminal doesn't quit it.
    (bin/"tokenburn").write <<~SH
      #!/bin/bash
      if [ $# -gt 0 ]; then
        exec "#{opt_prefix}/TokenBurn.app/Contents/MacOS/TokenBurn" "$@"
      fi
      exec /usr/bin/open "#{opt_prefix}/TokenBurn.app"
    SH
  end

  def caveats
    <<~EOS
      TokenBurn is a menu bar app with no Dock icon. Start it with:
        tokenburn

      To start it from Finder, link it into Applications:
        ln -s "#{opt_prefix}/TokenBurn.app" /Applications/TokenBurn.app

      To start it at login, tick Launch at Login in its panel.

      After an upgrade, quit the running copy, start it again, and check that
      Launch at Login is still ticked.
    EOS
  end

  test do
    assert_match "PASS", shell_output("#{bin}/tokenburn --selftest")
  end
end
