cask "mewbox" do
  version "VERSION"

  on_macos do
    arch arm: "arm64", intel: "amd64"

    sha256 arm:   "ARM_SHA256",
           intel: "AMD_SHA256"

    url "https://github.com/koko123as/LineCat/releases/download/v#{version}/MewBox-#{version}-macos-#{arch}.dmg"
  end

  name "MewBox"
  desc "Multi-platform proxy client based on the Concord core"
  homepage "https://github.com/koko123as/LineCat"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on :macos

  app "MewBox.app"

  postflight_steps do
    run "/usr/bin/xattr",
        args:           ["-rd", "com.apple.quarantine", "{{appdir}}/MewBox.app"],
        writable_paths: ["MewBox.app"],
        writable_base:  :appdir
  end

  uninstall quit: [
    "com.season.box",
  ]

  zap trash: [
    "~/Library/Application Support/com.season.box",
    "~/Library/Caches/com.season.box",
    "~/Library/Preferences/com.season.box.plist",
    "~/Library/Saved Application State/com.season.box.savedState",
  ]
end
