class Gaia < Formula
  include Language::Python::Virtualenv

  desc "Audio similarity and classification library"
  homepage "https://github.com/MTG/gaia"
  url "https://github.com/MTG/gaia/archive/refs/tags/v2.4.7.tar.gz"
  sha256 "b3e03aaaff81d68730d67392a135ac3fdfdf022880c66632ab188d2fe084cda3"
  license "AGPL-3.0-only"
  head "https://github.com/MTG/gaia.git", branch: "master"

  depends_on "pkgconf" => :build
  depends_on "swig" => :build
  # Gaia compiles with -std=c++11, which Eigen 5 (`eigen`) no longer supports.
  depends_on "eigen@3"
  depends_on "libyaml"
  depends_on "python@3.14"
  # Gaia's build (waf `qt5` tool) is Qt 5 only. Note: qt@5 is deprecated in
  # homebrew-core and scheduled to be disabled on 2027-05-19.
  depends_on "qt@5"

  resource "pyyaml" do
    url "https://files.pythonhosted.org/packages/76/b8/c0b780928e2fb1c87e9e375818c6f121da2398b071012d1747be300b83f4/pyyaml-6.0.4.tar.gz"
    sha256 "e24bf71af8a432d7808fabff134d38dfe16d3cbb41f2873bb4b1e42422de0a1a"
  end

  # Build-only: Gaia bundles waf 2.0.19, whose python tool does an unguarded
  # `from distutils.sysconfig import ...`. distutils was removed in Python 3.12;
  # setuptools provides a drop-in shim.
  resource "setuptools" do
    url "https://files.pythonhosted.org/packages/70/b3/c19426f783614d625699a4b247faf628ea9ab1db228674491767b417f9e1/setuptools-84.2.1.tar.gz"
    sha256 "3ff8b3b5492a0aa66960f4419365a86b84e013070d4313e4d4a6894f5d64d6bc"
  end

  def install
    build_venv = virtualenv_create(buildpath/"build-venv", python3)
    build_venv.pip_install resource("setuptools")
    waf_python = buildpath/"build-venv/bin/python"

    # Install the bindings into the keg, not HOMEBREW_PREFIX (not writable during the build).
    site_packages = Language::Python.site_packages(python3)
    ENV["PYTHONDIR"] = ENV["PYTHONARCHDIR"] = (prefix/site_packages).to_s

    system waf_python, "waf", "configure", "--with-python-bindings", "--prefix=#{prefix}"
    system waf_python, "waf"
    system waf_python, "waf", "install"

    # Runtime Python dependency, exposed to Homebrew's Python via a .pth file.
    # (`Language::Python.setup_install_args`, used previously, was removed from Homebrew.)
    venv = virtualenv_create(libexec, python3)
    venv.pip_install resource("pyyaml")
    (prefix/site_packages/"homebrew-gaia.pth").write "import site; site.addsitedir('#{venv.site_packages}')\n"
  end

  test do
    system python3, "-c", "import gaia2; print(gaia2.DataSet())"
  end
end
