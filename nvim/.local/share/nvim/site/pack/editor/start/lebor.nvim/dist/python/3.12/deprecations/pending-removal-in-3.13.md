[3.12.16 Documentation](../index.md) » Pending Removal in Python 3.13

# Pending Removal in Python 3.13

Modules (see [**PEP 594**](https://peps.python.org/pep-0594/)):

- [`aifc`](../library/aifc.md#module-aifc)
- [`audioop`](../library/audioop.md#module-audioop)
- [`cgi`](../library/cgi.md#module-cgi)
- [`cgitb`](../library/cgitb.md#module-cgitb)
- [`chunk`](../library/chunk.md#module-chunk)
- [`crypt`](../library/crypt.md#module-crypt)
- [`imghdr`](../library/imghdr.md#module-imghdr)
- [`mailcap`](../library/mailcap.md#module-mailcap)
- [`msilib`](../library/msilib.md#module-msilib)
- [`nis`](../library/nis.md#module-nis)
- [`nntplib`](../library/nntplib.md#module-nntplib)
- [`ossaudiodev`](../library/ossaudiodev.md#module-ossaudiodev)
- [`pipes`](../library/pipes.md#module-pipes)
- [`sndhdr`](../library/sndhdr.md#module-sndhdr)
- [`spwd`](../library/spwd.md#module-spwd)
- [`sunau`](../library/sunau.md#module-sunau)
- [`telnetlib`](../library/telnetlib.md#module-telnetlib)
- [`uu`](../library/uu.md#module-uu)
- [`xdrlib`](../library/xdrlib.md#module-xdrlib)

Other modules:

- `lib2to3`, and the **2to3** program ([gh-84540](https://github.com/python/cpython/issues/84540))

APIs:

- `configparser.LegacyInterpolation` ([gh-90765](https://github.com/python/cpython/issues/90765))
- `locale.resetlocale()` ([gh-90817](https://github.com/python/cpython/issues/90817))
- `turtle.RawTurtle.settiltangle()` ([gh-50096](https://github.com/python/cpython/issues/50096))
- `unittest.findTestCases()` ([gh-50096](https://github.com/python/cpython/issues/50096))
- `unittest.getTestCaseNames()` ([gh-50096](https://github.com/python/cpython/issues/50096))
- `unittest.makeSuite()` ([gh-50096](https://github.com/python/cpython/issues/50096))
- `unittest.TestProgram.usageExit()` ([gh-67048](https://github.com/python/cpython/issues/67048))
- `webbrowser.MacOSX` ([gh-86421](https://github.com/python/cpython/issues/86421))
- [`classmethod`](../library/functions.md#classmethod) descriptor chaining ([gh-89519](https://github.com/python/cpython/issues/89519))
- [`importlib.resources`](../library/importlib.resources.md#module-importlib.resources) deprecated methods:
  - `contents()`
  - `is_resource()`
  - `open_binary()`
  - `open_text()`
  - `path()`
  - `read_binary()`
  - `read_text()`

  Use [`importlib.resources.files()`](../library/importlib.resources.md#importlib.resources.files) instead. Refer to [importlib-resources: Migrating from Legacy](https://importlib-resources.readthedocs.io/en/latest/using.html#migrating-from-legacy) ([gh-106531](https://github.com/python/cpython/issues/106531))
