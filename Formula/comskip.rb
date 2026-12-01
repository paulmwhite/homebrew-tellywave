# Commercial detector that TellyWave runs on recordings. Built from the upstream commit that
# docker/Dockerfile and apple/scripts/build-mac-server-runtime.sh pin, against Homebrew's ffmpeg@7.
# The bottle and its source are built by the tap's bottle workflow (docs/homebrew.md).
class Comskip < Formula
  desc "Commercial break detector for recorded TV"
  homepage "https://github.com/erikkaashoek/Comskip"
  url "https://github.com/erikkaashoek/Comskip/archive/55b0bcd018ddb9dacfad79addc48df55c1411073.tar.gz"
  version "0.83"
  sha256 "70f10802d1404f87e96c0d0e0777570c1b0494beacf09ebf87999886acac32c1"
  license "GPL-2.0-or-later"

  bottle do
    root_url "https://github.com/paulmwhite/homebrew-tellywave/releases/download/comskip-0.83"
    rebuild 1
    sha256 cellar: :any, arm64_tahoe: "b8a0bdb8c6e5c86b4c3d1e3990088403aa742948ee8d07070f4f5746cb37f159"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libtool" => :build
  depends_on "pkgconf" => :build
  depends_on "argtable"
  depends_on "ffmpeg@7"

  def install
    ENV.prepend_path "PKG_CONFIG_PATH", formula_opt_lib("ffmpeg@7")/"pkgconfig"
    ENV.append "CFLAGS", "-std=gnu11 -include ctype.h -include stdlib.h -include string.h -include strings.h -w"
    system "./autogen.sh"
    system "./configure", *std_configure_args
    system "make", "comskip"
    bin.install "comskip"
  end

  test do
    video = testpath/"clip.ts"
    system formula_opt_bin("ffmpeg@7")/"ffmpeg", "-loglevel", "error",
           "-f", "lavfi", "-i", "testsrc=duration=10:size=320x240:rate=25",
           "-f", "lavfi", "-i", "sine=duration=10", "-shortest",
           "-c:v", "mpeg2video", "-c:a", "mp2", "-f", "mpegts", video
    system bin/"comskip", "--output=#{testpath}", video
    assert_path_exists testpath/"clip.txt"
  end
end
