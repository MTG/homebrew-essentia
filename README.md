# Homebrew-Essentia
Homebrew formulas for Essentia and Gaia installation

Install homebrew tap:
```
brew tap MTG/essentia
```

Install Essentia (pinned to a tested commit of the master branch):
```
brew install essentia
```

Install compiling the latest code from the master branch instead:
```
brew install essentia --HEAD
```
Note: Homebrew reports any `--HEAD` build as a "Tier 3 configuration". That
message is informational; check the output above it for the actual result.

Install with Gaia support:
```
brew install essentia --with-gaia
```

Install with TensorFlow support (uses Homebrew's `libtensorflow`):
```
brew install essentia --with-libtensorflow
```

Install with ONNX Runtime support:
```
brew install essentia --with-onnxruntime
```

By default, the installation includes Python bindings for Homebrew's `python@3.14`
(`import essentia` works with `$(brew --prefix python@3.14)/bin/python3.14`). If you want
to skip building the Python extension, use the `--without-python` flag.

Users of virtualenvs or other Python versions may prefer the PyPI wheels instead:
```
pip install essentia
```
