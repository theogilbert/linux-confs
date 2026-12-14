[3.12.16 Documentation](../index.md) » Pending Removal in Python 3.14

# Pending Removal in Python 3.14

- The `ma_version_tag` field in [`PyDictObject`](https://docs.python.org/3.12/c-api/dict.html#c.PyDictObject) for extension modules ([**PEP 699**](https://peps.python.org/pep-0699/); [gh-101193](https://github.com/python/cpython/issues/101193)).
- Creating [`immutable types`](https://docs.python.org/3.12/c-api/typeobj.html#c.Py_TPFLAGS_IMMUTABLETYPE) with mutable bases ([gh-95388](https://github.com/python/cpython/issues/95388)).
- Functions to configure Python’s initialization, deprecated in Python 3.11:
  - `PySys_SetArgvEx()`: Set [`PyConfig.argv`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.argv) instead.
  - `PySys_SetArgv()`: Set [`PyConfig.argv`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.argv) instead.
  - `Py_SetProgramName()`: Set [`PyConfig.program_name`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.program_name) instead.
  - `Py_SetPythonHome()`: Set [`PyConfig.home`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.home) instead.

  The [`Py_InitializeFromConfig()`](https://docs.python.org/3.12/c-api/init_config.html#c.Py_InitializeFromConfig) API should be used with [`PyConfig`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig) instead.
- Global configuration variables:
  - [`Py_DebugFlag`](https://docs.python.org/3.12/c-api/init.html#c.Py_DebugFlag): Use [`PyConfig.parser_debug`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.parser_debug) instead.
  - [`Py_VerboseFlag`](https://docs.python.org/3.12/c-api/init.html#c.Py_VerboseFlag): Use [`PyConfig.verbose`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.verbose) instead.
  - [`Py_QuietFlag`](https://docs.python.org/3.12/c-api/init.html#c.Py_QuietFlag): Use [`PyConfig.quiet`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.quiet) instead.
  - [`Py_InteractiveFlag`](https://docs.python.org/3.12/c-api/init.html#c.Py_InteractiveFlag): Use [`PyConfig.interactive`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.interactive) instead.
  - [`Py_InspectFlag`](https://docs.python.org/3.12/c-api/init.html#c.Py_InspectFlag): Use [`PyConfig.inspect`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.inspect) instead.
  - [`Py_OptimizeFlag`](https://docs.python.org/3.12/c-api/init.html#c.Py_OptimizeFlag): Use [`PyConfig.optimization_level`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.optimization_level) instead.
  - [`Py_NoSiteFlag`](https://docs.python.org/3.12/c-api/init.html#c.Py_NoSiteFlag): Use [`PyConfig.site_import`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.site_import) instead.
  - [`Py_BytesWarningFlag`](https://docs.python.org/3.12/c-api/init.html#c.Py_BytesWarningFlag): Use [`PyConfig.bytes_warning`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.bytes_warning) instead.
  - [`Py_FrozenFlag`](https://docs.python.org/3.12/c-api/init.html#c.Py_FrozenFlag): Use [`PyConfig.pathconfig_warnings`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.pathconfig_warnings) instead.
  - [`Py_IgnoreEnvironmentFlag`](https://docs.python.org/3.12/c-api/init.html#c.Py_IgnoreEnvironmentFlag): Use [`PyConfig.use_environment`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.use_environment) instead.
  - [`Py_DontWriteBytecodeFlag`](https://docs.python.org/3.12/c-api/init.html#c.Py_DontWriteBytecodeFlag): Use [`PyConfig.write_bytecode`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.write_bytecode) instead.
  - [`Py_NoUserSiteDirectory`](https://docs.python.org/3.12/c-api/init.html#c.Py_NoUserSiteDirectory): Use [`PyConfig.user_site_directory`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.user_site_directory) instead.
  - [`Py_UnbufferedStdioFlag`](https://docs.python.org/3.12/c-api/init.html#c.Py_UnbufferedStdioFlag): Use [`PyConfig.buffered_stdio`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.buffered_stdio) instead.
  - [`Py_HashRandomizationFlag`](https://docs.python.org/3.12/c-api/init.html#c.Py_HashRandomizationFlag): Use [`PyConfig.use_hash_seed`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.use_hash_seed) and [`PyConfig.hash_seed`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.hash_seed) instead.
  - [`Py_IsolatedFlag`](https://docs.python.org/3.12/c-api/init.html#c.Py_IsolatedFlag): Use [`PyConfig.isolated`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.isolated) instead.
  - [`Py_LegacyWindowsFSEncodingFlag`](https://docs.python.org/3.12/c-api/init.html#c.Py_LegacyWindowsFSEncodingFlag): Use [`PyPreConfig.legacy_windows_fs_encoding`](https://docs.python.org/3.12/c-api/init_config.html#c.PyPreConfig.legacy_windows_fs_encoding) instead.
  - [`Py_LegacyWindowsStdioFlag`](https://docs.python.org/3.12/c-api/init.html#c.Py_LegacyWindowsStdioFlag): Use [`PyConfig.legacy_windows_stdio`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.legacy_windows_stdio) instead.
  - `Py_FileSystemDefaultEncoding`: Use [`PyConfig.filesystem_encoding`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.filesystem_encoding) instead.
  - `Py_HasFileSystemDefaultEncoding`: Use [`PyConfig.filesystem_encoding`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.filesystem_encoding) instead.
  - `Py_FileSystemDefaultEncodeErrors`: Use [`PyConfig.filesystem_errors`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig.filesystem_errors) instead.
  - `Py_UTF8Mode`: Use [`PyPreConfig.utf8_mode`](https://docs.python.org/3.12/c-api/init_config.html#c.PyPreConfig.utf8_mode) instead. (see [`Py_PreInitialize()`](https://docs.python.org/3.12/c-api/init_config.html#c.Py_PreInitialize))

  The [`Py_InitializeFromConfig()`](https://docs.python.org/3.12/c-api/init_config.html#c.Py_InitializeFromConfig) API should be used with [`PyConfig`](https://docs.python.org/3.12/c-api/init_config.html#c.PyConfig) instead.
