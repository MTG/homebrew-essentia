class Gaia < Formula
  include Language::Python::Virtualenv

  desc "Audio similarity and classification library"
  homepage "https://essentia.upf.edu"
  url "https://github.com/MTG/gaia/archive/refs/tags/v2.4.6.tar.gz"
  sha256 "9e7f57150d3bb9547477624b44103743841409226681bc4b3773dbddfd610b39"
  head "https://github.com/MTG/gaia.git"

  depends_on "eigen"
  depends_on "libyaml"
  depends_on "pkg-config"
  depends_on "python@3.11"
  depends_on "qt@5"
  depends_on "swig"

  resource "PyYAML" do
    url "https://files.pythonhosted.org/packages/e3/e8/b3212641ee2718d556df0f23f78de8303f068fe29cdaa7a91018849582fe/PyYAML-5.1.2.tar.gz"
    sha256 "01adf0b6c6f61bd11af6e10ca52b7d4057dd0be0343eb9283c878cf3af56aee4"
  end

  def install
    # venv = virtualenv_create(libexec, "python3")
    # venv.pip_install resource("PyYAML")

    system formula_opt_bin("python@3.11")/"python3", "waf", "configure", "--with-python-bindings",
                                          "--prefix=#{prefix}"
    system formula_opt_bin("python@3.11")/"python3", "waf"
    system formula_opt_bin("python@3.11")/"python3", "waf", "install"

    resource("PyYAML").stage do
      system formula_opt_bin("python@3.11")/"python3", *Language::Python.setup_install_args(libexec)
    end

    version = Language::Python.major_minor_version formula_opt_bin("python@3.11")/"python3"
    site_packages = "lib/python#{version}/site-packages"
    pth_contents = "import site; site.addsitedir('#{libexec/site_packages}')\n"
    (prefix/site_packages/"homebrew-gaia.pth").write pth_contents
  end

  test do
    system formula_opt_bin("python@3.11")/"python3", "-c", "import pygaia"
  end
end
