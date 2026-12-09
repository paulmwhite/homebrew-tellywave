# TellyWave Server is proprietary: this formula installs a prebuilt tarball of its own code and
# npm dependencies from tellywave.app. ffmpeg and comskip come from Homebrew (docs/homebrew.md).
class Tellywave < Formula
  desc "Self-hosted live TV and DVR for UK Freeview households"
  homepage "https://tellywave.app"
  url "https://tellywave.app/download/server/0.3.0/tellywave-server-0.3.0.tar.gz"
  sha256 "9c2221588046e5c54e22c2f182a5ac7b8b01ae4ba33661eb2d30f39a314d503a"
  license :cannot_represent

  depends_on "ffmpeg@7"
  depends_on :macos
  depends_on "node@24"
  depends_on "paulmwhite/tellywave/comskip"

  def install
    libexec.install Dir["*"]
    prefix.install_symlink libexec/"NOTICE", libexec/"THIRD_PARTY_NOTICES", libexec/"EULA.txt"

    (bin/"tellywave-server").write <<~SH
      #!/bin/bash
      set -euo pipefail
      export TELLYWAVE_INSTALL=homebrew
      export TELLYWAVE_CONFIG_DIR="${TELLYWAVE_CONFIG_DIR:-#{var}/tellywave}"
      export TELLYWAVE_FFMPEG="${TELLYWAVE_FFMPEG:-#{formula_opt_bin("ffmpeg@7")}/ffmpeg}"
      export TELLYWAVE_FFPROBE="${TELLYWAVE_FFPROBE:-#{formula_opt_bin("ffmpeg@7")}/ffprobe}"
      export TELLYWAVE_COMSKIP="${TELLYWAVE_COMSKIP:-#{formula_opt_bin("paulmwhite/tellywave/comskip")}/comskip}"
      exec "#{formula_opt_bin("node@24")}/node" "#{opt_libexec}/server/dist/main.js"
    SH
  end

  post_install_steps do
    mkdir_p "tellywave/recordings", base: :var
  end

  service do
    run ["/usr/bin/caffeinate", "-is", opt_bin/"tellywave-server"]
    keep_alive true
    working_dir var/"tellywave"
    log_path var/"log/tellywave.log"
    error_log_path var/"log/tellywave.log"
  end

  def caveats
    <<~EOS
      Start TellyWave and open it to set up the owner account:
        brew services start tellywave
        open http://tellywave.local:8355

      To start at boot, with no one signed in (for an always-on Mac):
        sudo brew services start --sudo-service-user "$USER" tellywave

      macOS asks for Local Network access on behalf of "node": allow it, or the server can't
      find your tuner or be found by the apps. If you declined, turn on "node" under System
      Settings > Privacy & Security > Local Network.

      Quit the TellyWave Server app first if you have it: both use port 8355.

      Recordings go to #{var}/tellywave/recordings unless you choose another folder in the
      browser settings. The log is #{var}/log/tellywave.log. Settings in
      ~/.homebrew/services/tellywave.env override the defaults.
    EOS
  end

  test do
    port = free_port
    ENV["TELLYWAVE_CONFIG_DIR"] = testpath/"config"
    ENV["TELLYWAVE_PORT"] = port.to_s
    ENV["TELLYWAVE_WEB_PORT"] = "0"
    ENV["TELLYWAVE_MDNS"] = "false"
    pid = spawn bin/"tellywave-server", [:out, :err] => (testpath/"server.log").to_s
    begin
      sleep 1 until quiet_system("curl", "--silent", "--fail", "http://127.0.0.1:#{port}/api/v1/health") ||
                    !quiet_system("kill", "-0", pid.to_s)
      assert_match "ok", shell_output("curl --silent http://127.0.0.1:#{port}/api/v1/health")
    ensure
      Process.kill("TERM", pid)
      Process.wait(pid)
    end
  end
end
