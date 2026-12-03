class Essentia < Formula
  include Language::Python::Virtualenv

  desc "Library for audio analysis and audio-based music information retrieval"
  homepage "https://essentia.upf.edu"
  # Essentia has not tagged a release since v2.1_beta5 (2019), so pin a tested
  # commit from master. This lets `brew install essentia` work without --HEAD
  # (a --HEAD build is always reported by Homebrew as a "Tier 3 configuration").
  url "https://github.com/MTG/essentia.git",
      revision: "df27f949d7827a43b4afc216fd5c788454b0f8a4"
  version "2.1-beta6-dev-20261118"
  license "AGPL-3.0-only"
  head "https://github.com/MTG/essentia.git", branch: "master"

  option "without-python", "Build without Python bindings"

  depends_on "pkgconf" => :build
  depends_on "chromaprint"
  # Eigen 5 is now `eigen`; Essentia (and Gaia, which forces -std=c++11) are tested against Eigen 3.
  depends_on "eigen@3"
  # Essentia master uses the FFmpeg >= 5.1 channel-layout API and is built upstream against 7.1.
  depends_on "ffmpeg@7"
  depends_on "fftw"
  depends_on "libsamplerate"
  depends_on "libyaml"
  # Waf itself runs on Python, so this is needed even when building without bindings.
  depends_on "python@3.14"
  depends_on "taglib" # formerly `libtag`
  depends_on "gaia" => :optional
  depends_on "libtensorflow" => :optional # the `tensorflow` formula no longer exists
  depends_on "onnxruntime" => :optional
  depends_on "numpy" if build.with? "python"

  resource "pyyaml" do
    url "https://files.pythonhosted.org/packages/76/b8/c0b780928e2fb1c87e9e375818c6f121da2398b071012d1747be300b83f4/pyyaml-6.0.4.tar.gz"
    sha256 "e24bf71af8a432d7808fabff134d38dfe16d3cbb41f2873bb4b1e42422de0a1a"
  end

  resource "six" do
    url "https://files.pythonhosted.org/packages/94/e7/b2c673351809dca68a0e064b6af791aa332cf192da575fd474ed7d6f16a2/six-1.17.0.tar.gz"
    sha256 "ff70335d468e7eb6ec65b95b99d3a2836546063f63acc5171de367e834932a81"
  end

  def install
    # src/examples/wscript has an unused `import distutils.sysconfig`, and distutils
    # was removed in Python 3.12. audit_result: false keeps --HEAD working once
    # upstream drops the line.
    inreplace "src/examples/wscript", /^import distutils\.sysconfig\n/, "", audit_result: false

    # TagLib 2.x headers require C++17 (Essentia defaults to -std=c++14).
    build_flags = %W[
      --mode=release
      --std=c++17
      --with-examples
      --with-vamp
      --prefix=#{prefix}
    ]
    build_flags << "--with-gaia" if build.with? "gaia"
    build_flags << "--with-tensorflow" if build.with? "libtensorflow"
    build_flags << "--with-onnx" if build.with? "onnxruntime"

    system python3, "waf", "configure", *build_flags
    system python3, "waf"
    system python3, "waf", "install"

    return if build.without? "python"

    # Build the Python extension against the library we just installed.
    ENV.prepend_path "PKG_CONFIG_PATH", lib/"pkgconfig"
    # Without this, waf asks Homebrew's Python for its site-packages and gets
    # HOMEBREW_PREFIX/lib/pythonX.Y/site-packages, which is outside the keg and
    # not writable during the build. Install into the keg; `brew link` exposes it.
    site_packages = Language::Python.site_packages(python3)
    ENV["PYTHONDIR"] = ENV["PYTHONARCHDIR"] = (prefix/site_packages).to_s
    system python3, "waf", "configure", "--mode=release", "--std=c++17", "--only-python", "--prefix=#{prefix}"
    system python3, "waf"
    system python3, "waf", "install"

    # Pure-Python runtime dependencies live in a private virtualenv, exposed
    # to Homebrew's Python through a .pth file next to the essentia package.
    # (`Language::Python.setup_install_args`, used previously, was removed from Homebrew.)
    venv = virtualenv_create(libexec, python3)
    venv.pip_install resources
    (prefix/site_packages/"homebrew-essentia.pth").write "import site; site.addsitedir('#{venv.site_packages}')\n"
  end

  test do
    system bin/"essentia_streaming_extractor_music", test_fixtures("test.mp3"), testpath/"out.json"
    assert_path_exists testpath/"out.json"

    if build.with? "python"
      system python3, "-c", <<~PYTHON
        import essentia.standard as es
        audio = es.MonoLoader(filename="#{test_fixtures("test.mp3")}")()
        assert len(audio) > 0
      PYTHON
    end
  end
end
