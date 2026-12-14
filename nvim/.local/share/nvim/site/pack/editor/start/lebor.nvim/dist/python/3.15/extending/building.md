[3.15.3 documentation](../index.md) » [Extending and Embedding the Python Interpreter](index.md) » Building C and C++ Extensions

# Building C and C++ Extensions

A C extension for CPython is a shared library (for example, a `.so` file on Linux, `.pyd` on Windows), which exports an *initialization function*.

See [Defining extension modules](https://docs.python.org/3.15/c-api/extension-modules.html#extension-modules) for details.

## Building C and C++ Extensions with setuptools

Building, packaging and distributing extension modules is best done with third-party tools, and is out of scope of this document. One suitable tool is Setuptools, whose documentation can be found at [https://setuptools.pypa.io/en/latest/setuptools.html](https://setuptools.pypa.io/en/latest/setuptools.html).

The [`distutils`](../library/distutils.md#module-distutils) module, which was included in the standard library until Python 3.12, is now maintained as part of Setuptools.
