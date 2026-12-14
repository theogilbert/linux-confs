[3.12.16 Documentation](../index.md) » Pending Removal in Python 3.15

# Pending Removal in Python 3.15

- The bundled copy of `libmpdecimal`.
- The [`PyImport_ImportModuleNoBlock()`](https://docs.python.org/3.12/c-api/import.html#c.PyImport_ImportModuleNoBlock): Use [`PyImport_ImportModule()`](https://docs.python.org/3.12/c-api/import.html#c.PyImport_ImportModule) instead.
- [`PyWeakref_GetObject()`](https://docs.python.org/3.12/c-api/weakref.html#c.PyWeakref_GetObject) and [`PyWeakref_GET_OBJECT()`](https://docs.python.org/3.12/c-api/weakref.html#c.PyWeakref_GET_OBJECT): Use `PyWeakref_GetRef()` instead.
- [`Py_UNICODE`](https://docs.python.org/3.12/c-api/unicode.html#c.Py_UNICODE) type and the `Py_UNICODE_WIDE` macro: Use `wchar_t` instead.
- Python initialization functions:
  - [`PySys_ResetWarnOptions()`](https://docs.python.org/3.12/c-api/sys.html#c.PySys_ResetWarnOptions): Clear [`sys.warnoptions`](../library/sys.md#sys.warnoptions) and `warnings.filters` instead.
  - [`Py_GetExecPrefix()`](https://docs.python.org/3.12/c-api/init.html#c.Py_GetExecPrefix): Get [`sys.exec_prefix`](../library/sys.md#sys.exec_prefix) instead.
  - [`Py_GetPath()`](https://docs.python.org/3.12/c-api/init.html#c.Py_GetPath): Get [`sys.path`](../library/sys.md#sys.path) instead.
  - [`Py_GetPrefix()`](https://docs.python.org/3.12/c-api/init.html#c.Py_GetPrefix): Get [`sys.prefix`](../library/sys.md#sys.prefix) instead.
  - [`Py_GetProgramFullPath()`](https://docs.python.org/3.12/c-api/init.html#c.Py_GetProgramFullPath): Get [`sys.executable`](../library/sys.md#sys.executable) instead.
  - [`Py_GetProgramName()`](https://docs.python.org/3.12/c-api/init.html#c.Py_GetProgramName): Get [`sys.executable`](../library/sys.md#sys.executable) instead.
  - [`Py_GetPythonHome()`](https://docs.python.org/3.12/c-api/init.html#c.Py_GetPythonHome): Get [`PyConfig.home`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.home) or the [`PYTHONHOME`](../using/cmdline.md#envvar-PYTHONHOME) environment variable instead.
