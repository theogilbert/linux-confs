[3.12.16 Documentation](../index.md) » Deprecations

# Deprecations

## Pending Removal in Python 3.13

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

## Pending Removal in Python 3.14

- [`argparse`](../library/argparse.md#module-argparse): The *type*, *choices*, and *metavar* parameters of `argparse.BooleanOptionalAction` are deprecated and will be removed in 3.14. (Contributed by Nikita Sobolev in [gh-92248](https://github.com/python/cpython/issues/92248).)
- [`ast`](../library/ast.md#module-ast): The following features have been deprecated in documentation since Python 3.8, now cause a [`DeprecationWarning`](../library/exceptions.md#DeprecationWarning) to be emitted at runtime when they are accessed or used, and will be removed in Python 3.14:
  - `ast.Num`
  - `ast.Str`
  - `ast.Bytes`
  - `ast.NameConstant`
  - `ast.Ellipsis`

  Use [`ast.Constant`](../library/ast.md#ast.Constant) instead. (Contributed by Serhiy Storchaka in [gh-90953](https://github.com/python/cpython/issues/90953).)
- [`asyncio`](../library/asyncio.md#module-asyncio):
  - The child watcher classes [`MultiLoopChildWatcher`](../library/asyncio-policy.md#asyncio.MultiLoopChildWatcher), [`FastChildWatcher`](../library/asyncio-policy.md#asyncio.FastChildWatcher), [`AbstractChildWatcher`](../library/asyncio-policy.md#asyncio.AbstractChildWatcher) and [`SafeChildWatcher`](../library/asyncio-policy.md#asyncio.SafeChildWatcher) are deprecated and will be removed in Python 3.14. (Contributed by Kumar Aditya in [gh-94597](https://github.com/python/cpython/issues/94597).)
  - [`asyncio.set_child_watcher()`](../library/asyncio-policy.md#asyncio.set_child_watcher), [`asyncio.get_child_watcher()`](../library/asyncio-policy.md#asyncio.get_child_watcher), [`asyncio.AbstractEventLoopPolicy.set_child_watcher()`](../library/asyncio-policy.md#asyncio.AbstractEventLoopPolicy.set_child_watcher) and [`asyncio.AbstractEventLoopPolicy.get_child_watcher()`](../library/asyncio-policy.md#asyncio.AbstractEventLoopPolicy.get_child_watcher) are deprecated and will be removed in Python 3.14. (Contributed by Kumar Aditya in [gh-94597](https://github.com/python/cpython/issues/94597).)
  - The [`get_event_loop()`](../library/asyncio-eventloop.md#asyncio.get_event_loop) method of the default event loop policy now emits a [`DeprecationWarning`](../library/exceptions.md#DeprecationWarning) if there is no current event loop set and it decides to create one. (Contributed by Serhiy Storchaka and Guido van Rossum in [gh-100160](https://github.com/python/cpython/issues/100160).)
- [`collections.abc`](../library/collections.abc.md#module-collections.abc): Deprecated [`ByteString`](../library/collections.abc.md#collections.abc.ByteString). Prefer `Sequence` or [`Buffer`](../library/collections.abc.md#collections.abc.Buffer). For use in typing, prefer a union, like `bytes | bytearray`, or [`collections.abc.Buffer`](../library/collections.abc.md#collections.abc.Buffer). (Contributed by Shantanu Jain in [gh-91896](https://github.com/python/cpython/issues/91896).)
- [`email`](../library/email.md#module-email): Deprecated the *isdst* parameter in [`email.utils.localtime()`](../library/email.utils.md#email.utils.localtime). (Contributed by Alan Williams in [gh-72346](https://github.com/python/cpython/issues/72346).)
- [`importlib`](../library/importlib.md#module-importlib): `__package__` and `__cached__` will cease to be set or taken into consideration by the import system ([gh-97879](https://github.com/python/cpython/issues/97879)).
- [`importlib.abc`](../library/importlib.md#module-importlib.abc) deprecated classes:
  - `importlib.abc.ResourceReader`
  - `importlib.abc.Traversable`
  - `importlib.abc.TraversableResources`

  Use [`importlib.resources.abc`](../library/importlib.resources.abc.md#module-importlib.resources.abc) classes instead:
  - [`importlib.resources.abc.Traversable`](../library/importlib.resources.abc.md#importlib.resources.abc.Traversable)
  - [`importlib.resources.abc.TraversableResources`](../library/importlib.resources.abc.md#importlib.resources.abc.TraversableResources)

  (Contributed by Jason R. Coombs and Hugo van Kemenade in [gh-93963](https://github.com/python/cpython/issues/93963).)
- [`itertools`](../library/itertools.md#module-itertools) had undocumented, inefficient, historically buggy, and inconsistent support for copy, deepcopy, and pickle operations. This will be removed in 3.14 for a significant reduction in code volume and maintenance burden. (Contributed by Raymond Hettinger in [gh-101588](https://github.com/python/cpython/issues/101588).)
- [`multiprocessing`](../library/multiprocessing.md#module-multiprocessing): The default start method will change to a safer one on Linux, BSDs, and other non-macOS POSIX platforms where `'fork'` is currently the default ([gh-84559](https://github.com/python/cpython/issues/84559)). Adding a runtime warning about this was deemed too disruptive as the majority of code is not expected to care. Use the [`get_context()`](../library/multiprocessing.md#multiprocessing.get_context) or [`set_start_method()`](../library/multiprocessing.md#multiprocessing.set_start_method) APIs to explicitly specify when your code *requires* `'fork'`. See [Contexts and start methods](../library/multiprocessing.md#multiprocessing-start-methods).
- [`pathlib`](../library/pathlib.md#module-pathlib): [`is_relative_to()`](../library/pathlib.md#pathlib.PurePath.is_relative_to) and [`relative_to()`](../library/pathlib.md#pathlib.PurePath.relative_to): passing additional arguments is deprecated.
- [`pkgutil`](../library/pkgutil.md#module-pkgutil): [`find_loader()`](../library/pkgutil.md#pkgutil.find_loader) and [`get_loader()`](../library/pkgutil.md#pkgutil.get_loader) now raise [`DeprecationWarning`](../library/exceptions.md#DeprecationWarning); use [`importlib.util.find_spec()`](../library/importlib.md#importlib.util.find_spec) instead. (Contributed by Nikita Sobolev in [gh-97850](https://github.com/python/cpython/issues/97850).)
- [`pty`](../library/pty.md#module-pty):
  - `master_open()`: use [`pty.openpty()`](../library/pty.md#pty.openpty).
  - `slave_open()`: use [`pty.openpty()`](../library/pty.md#pty.openpty).
- [`sqlite3`](../library/sqlite3.md#module-sqlite3):
  - [`version`](../library/sqlite3.md#sqlite3.version) and [`version_info`](../library/sqlite3.md#sqlite3.version_info).
  - [`execute()`](../library/sqlite3.md#sqlite3.Cursor.execute) and [`executemany()`](../library/sqlite3.md#sqlite3.Cursor.executemany) if [named placeholders](../library/sqlite3.md#sqlite3-placeholders) are used and *parameters* is a sequence instead of a [`dict`](../library/stdtypes.md#dict).
- [`typing`](../library/typing.md#module-typing): [`ByteString`](../library/typing.md#typing.ByteString), deprecated since Python 3.9, now causes a [`DeprecationWarning`](../library/exceptions.md#DeprecationWarning) to be emitted when it is used.
- [`urllib`](../library/urllib.md#module-urllib): `urllib.parse.Quoter` is deprecated: it was not intended to be a public API. (Contributed by Gregory P. Smith in [gh-88168](https://github.com/python/cpython/issues/88168).)

## Pending Removal in Python 3.15

- [`http.server.CGIHTTPRequestHandler`](../library/http.server.md#http.server.CGIHTTPRequestHandler) will be removed along with its related `--cgi` flag to `python -m http.server`. It was obsolete and rarely used. No direct replacement exists. *Anything* is better than CGI to interface a web server with a request handler.
- [`importlib`](../library/importlib.md#module-importlib):
  - `load_module()` method: use `exec_module()` instead.
- [`locale`](../library/locale.md#module-locale): [`locale.getdefaultlocale()`](../library/locale.md#locale.getdefaultlocale) was deprecated in Python 3.11 and originally planned for removal in Python 3.13 ([gh-90817](https://github.com/python/cpython/issues/90817)), but removal has been postponed to Python 3.15. Use [`locale.setlocale()`](../library/locale.md#locale.setlocale), [`locale.getencoding()`](../library/locale.md#locale.getencoding) and [`locale.getlocale()`](../library/locale.md#locale.getlocale) instead. (Contributed by Hugo van Kemenade in [gh-111187](https://github.com/python/cpython/issues/111187).)
- [`pathlib`](../library/pathlib.md#module-pathlib): [`pathlib.PurePath.is_reserved()`](../library/pathlib.md#pathlib.PurePath.is_reserved) is deprecated and scheduled for removal in Python 3.15. From Python 3.13 onwards, use `os.path.isreserved` to detect reserved paths on Windows.
- [`platform`](../library/platform.md#module-platform): [`java_ver()`](../library/platform.md#platform.java_ver) is deprecated and will be removed in 3.15. It was largely untested, had a confusing API, and was only useful for Jython support. (Contributed by Nikita Sobolev in [gh-116349](https://github.com/python/cpython/issues/116349).)
- [`sysconfig`](../library/sysconfig.md#module-sysconfig):
  - The *check_home* argument of [`sysconfig.is_python_build()`](../library/sysconfig.md#sysconfig.is_python_build) has been deprecated since Python 3.12.
- [`threading`](../library/threading.md#module-threading): Passing any arguments to [`threading.RLock()`](../library/threading.md#threading.RLock) is now deprecated. C version allows any numbers of args and kwargs, but they are just ignored. Python version does not allow any arguments. All arguments will be removed from [`threading.RLock()`](../library/threading.md#threading.RLock) in Python 3.15. (Contributed by Nikita Sobolev in [gh-102029](https://github.com/python/cpython/issues/102029).)
- [`typing.NamedTuple`](../library/typing.md#typing.NamedTuple):
  - The undocumented keyword argument syntax for creating `NamedTuple` classes (`NT = NamedTuple("NT", x=int)`) is deprecated, and will be disallowed in 3.15. Use the class-based syntax or the functional syntax instead.
- [`types`](../library/types.md#module-types):
  - [`types.CodeType`](../library/types.md#types.CodeType): Accessing [`co_lnotab`](../reference/datamodel.md#codeobject.co_lnotab) was deprecated in [**PEP 626**](https://peps.python.org/pep-0626/) since 3.10 and was planned to be removed in 3.12, but it only got a proper [`DeprecationWarning`](../library/exceptions.md#DeprecationWarning) in 3.12. May be removed in 3.15. (Contributed by Nikita Sobolev in [gh-101866](https://github.com/python/cpython/issues/101866).)
- [`typing`](../library/typing.md#module-typing):
  - When using the functional syntax to create a `NamedTuple` class, failing to pass a value to the *fields* parameter (`NT = NamedTuple("NT")`) is deprecated. Passing `None` to the *fields* parameter (`NT = NamedTuple("NT", None)`) is also deprecated. Both will be disallowed in Python 3.15. To create a `NamedTuple` class with 0 fields, use `class NT(NamedTuple): pass` or `NT = NamedTuple("NT", [])`.
- [`typing.TypedDict`](../library/typing.md#typing.TypedDict): When using the functional syntax to create a `TypedDict` class, failing to pass a value to the *fields* parameter (`TD = TypedDict("TD")`) is deprecated. Passing `None` to the *fields* parameter (`TD = TypedDict("TD", None)`) is also deprecated. Both will be disallowed in Python 3.15. To create a `TypedDict` class with 0 fields, use `class TD(TypedDict): pass` or `TD = TypedDict("TD", {})`.
- [`wave`](../library/wave.md#module-wave): Deprecate the `getmark()`, `setmark()` and `getmarkers()` methods of the [`wave.Wave_read`](../library/wave.md#wave.Wave_read) and [`wave.Wave_write`](../library/wave.md#wave.Wave_write) classes. They will be removed in Python 3.15. (Contributed by Victor Stinner in [gh-105096](https://github.com/python/cpython/issues/105096).)

## Pending Removal in Python 3.16

- The import system:
  - Setting [`__loader__`](../reference/datamodel.md#module.__loader__) on a module while failing to set [`__spec__.loader`](../library/importlib.md#importlib.machinery.ModuleSpec.loader) is deprecated. In Python 3.16, `__loader__` will cease to be set or taken into consideration by the import system or the standard library.
- [`array`](../library/array.md#module-array): [`array.array`](../library/array.md#array.array) `'u'` type (`wchar_t`): use the `'w'` type instead (`Py_UCS4`).
- [`builtins`](../library/builtins.md#module-builtins): `~bool`, bitwise inversion on bool.
- [`symtable`](../library/symtable.md#module-symtable): Deprecate [`symtable.Class.get_methods()`](../library/symtable.md#symtable.Class.get_methods) due to the lack of interest. (Contributed by Bénédikt Tran in [gh-119698](https://github.com/python/cpython/issues/119698).)

## Pending Removal in Future Versions

The following APIs will be removed in the future, although there is currently no date scheduled for their removal.

- [`argparse`](../library/argparse.md#module-argparse): Nesting argument groups and nesting mutually exclusive groups are deprecated.
- [`array`](../library/array.md#module-array)’s `'u'` format code ([gh-57281](https://github.com/python/cpython/issues/57281))
- [`builtins`](../library/builtins.md#module-builtins):
  - `bool(NotImplemented)`.
  - Generators: `throw(type, exc, tb)` and `athrow(type, exc, tb)` signature is deprecated: use `throw(exc)` and `athrow(exc)` instead, the single argument signature.
  - Currently Python accepts numeric literals immediately followed by keywords, for example `0in x`, `1or x`, `0if 1else 2`. It allows confusing and ambiguous expressions like `[0x1for x in y]` (which can be interpreted as `[0x1 for x in y]` or `[0x1f or x in y]`). A syntax warning is raised if the numeric literal is immediately followed by one of keywords [`and`](../reference/expressions.md#and), [`else`](../reference/compound_stmts.md#else), [`for`](../reference/compound_stmts.md#for), [`if`](../reference/compound_stmts.md#if), [`in`](../reference/expressions.md#in), [`is`](../reference/expressions.md#is) and [`or`](../reference/expressions.md#or). In a future release it will be changed to a syntax error. ([gh-87999](https://github.com/python/cpython/issues/87999))
  - Support for `__index__()` and `__int__()` method returning non-int type: these methods will be required to return an instance of a strict subclass of [`int`](../library/functions.md#int).
  - Support for `__float__()` method returning a strict subclass of [`float`](../library/functions.md#float): these methods will be required to return an instance of [`float`](../library/functions.md#float).
  - Support for `__complex__()` method returning a strict subclass of [`complex`](../library/functions.md#complex): these methods will be required to return an instance of [`complex`](../library/functions.md#complex).
  - Delegation of `int()` to `__trunc__()` method.
  - Passing a complex number as the *real* or *imag* argument in the [`complex()`](../library/functions.md#complex) constructor is now deprecated; it should only be passed as a single positional argument. (Contributed by Serhiy Storchaka in [gh-109218](https://github.com/python/cpython/issues/109218).)
- [`calendar`](../library/calendar.md#module-calendar): `calendar.January` and `calendar.February` constants are deprecated and replaced by [`calendar.JANUARY`](../library/calendar.md#calendar.JANUARY) and [`calendar.FEBRUARY`](../library/calendar.md#calendar.FEBRUARY). (Contributed by Prince Roshan in [gh-103636](https://github.com/python/cpython/issues/103636).)
- [`codeobject.co_lnotab`](../reference/datamodel.md#codeobject.co_lnotab): use the [`codeobject.co_lines()`](../reference/datamodel.md#codeobject.co_lines) method instead.
- [`datetime`](../library/datetime.md#module-datetime):
  - [`utcnow()`](../library/datetime.md#datetime.datetime.utcnow): use `datetime.datetime.now(tz=datetime.UTC)`.
  - [`utcfromtimestamp()`](../library/datetime.md#datetime.datetime.utcfromtimestamp): use `datetime.datetime.fromtimestamp(timestamp, tz=datetime.UTC)`.
- [`gettext`](../library/gettext.md#module-gettext): Plural value must be an integer.
- [`importlib`](../library/importlib.md#module-importlib):
  - [`cache_from_source()`](../library/importlib.md#importlib.util.cache_from_source) *debug_override* parameter is deprecated: use the *optimization* parameter instead.
- [`importlib.metadata`](../library/importlib.metadata.md#module-importlib.metadata):
  - `EntryPoints` tuple interface.
  - Implicit `None` on return values.
- [`mailbox`](../library/mailbox.md#module-mailbox): Use of StringIO input and text mode is deprecated, use BytesIO and binary mode instead.
- [`os`](../library/os.md#module-os): Calling [`os.register_at_fork()`](../library/os.md#os.register_at_fork) in multi-threaded process.
- `pydoc.ErrorDuringImport`: A tuple value for *exc_info* parameter is deprecated, use an exception instance.
- [`re`](../library/re.md#module-re): More strict rules are now applied for numerical group references and group names in regular expressions. Only sequence of ASCII digits is now accepted as a numerical reference. The group name in bytes patterns and replacement strings can now only contain ASCII letters and digits and underscore. (Contributed by Serhiy Storchaka in [gh-91760](https://github.com/python/cpython/issues/91760).)
- `sre_compile`, `sre_constants` and `sre_parse` modules.
- [`shutil`](../library/shutil.md#module-shutil): [`rmtree()`](../library/shutil.md#shutil.rmtree)’s *onerror* parameter is deprecated in Python 3.12; use the *onexc* parameter instead.
- [`ssl`](../library/ssl.md#module-ssl) options and protocols:
  - [`ssl.SSLContext`](../library/ssl.md#ssl.SSLContext) without protocol argument is deprecated.
  - [`ssl.SSLContext`](../library/ssl.md#ssl.SSLContext): [`set_npn_protocols()`](../library/ssl.md#ssl.SSLContext.set_npn_protocols) and `selected_npn_protocol()` are deprecated: use ALPN instead.
  - `ssl.OP_NO_SSL*` options
  - `ssl.OP_NO_TLS*` options
  - `ssl.PROTOCOL_SSLv3`
  - `ssl.PROTOCOL_TLS`
  - `ssl.PROTOCOL_TLSv1`
  - `ssl.PROTOCOL_TLSv1_1`
  - `ssl.PROTOCOL_TLSv1_2`
  - `ssl.TLSVersion.SSLv3`
  - `ssl.TLSVersion.TLSv1`
  - `ssl.TLSVersion.TLSv1_1`
- [`threading`](../library/threading.md#module-threading) methods:
  - `threading.Condition.notifyAll()`: use [`notify_all()`](../library/threading.md#threading.Condition.notify_all).
  - `threading.Event.isSet()`: use [`is_set()`](../library/threading.md#threading.Event.is_set).
  - `threading.Thread.isDaemon()`, [`threading.Thread.setDaemon()`](../library/threading.md#threading.Thread.setDaemon): use [`threading.Thread.daemon`](../library/threading.md#threading.Thread.daemon) attribute.
  - `threading.Thread.getName()`, [`threading.Thread.setName()`](../library/threading.md#threading.Thread.setName): use [`threading.Thread.name`](../library/threading.md#threading.Thread.name) attribute.
  - `threading.currentThread()`: use [`threading.current_thread()`](../library/threading.md#threading.current_thread).
  - `threading.activeCount()`: use [`threading.active_count()`](../library/threading.md#threading.active_count).
- [`typing.Text`](../library/typing.md#typing.Text) ([gh-92332](https://github.com/python/cpython/issues/92332)).
- [`unittest.IsolatedAsyncioTestCase`](../library/unittest.md#unittest.IsolatedAsyncioTestCase): it is deprecated to return a value that is not `None` from a test case.
- [`urllib.parse`](../library/urllib.parse.md#module-urllib.parse) deprecated functions: [`urlparse()`](../library/urllib.parse.md#urllib.parse.urlparse) instead
  - `splitattr()`
  - `splithost()`
  - `splitnport()`
  - `splitpasswd()`
  - `splitport()`
  - `splitquery()`
  - `splittag()`
  - `splittype()`
  - `splituser()`
  - `splitvalue()`
  - `to_bytes()`
- [`urllib.request`](../library/urllib.request.md#module-urllib.request): [`URLopener`](../library/urllib.request.md#urllib.request.URLopener) and [`FancyURLopener`](../library/urllib.request.md#urllib.request.FancyURLopener) style of invoking requests is deprecated. Use newer [`urlopen()`](../library/urllib.request.md#urllib.request.urlopen) functions and methods.
- [`wsgiref`](../library/wsgiref.md#module-wsgiref): `SimpleHandler.stdout.write()` should not do partial writes.
- [`xml.etree.ElementTree`](../library/xml.etree.elementtree.md#module-xml.etree.ElementTree): Testing the truth value of an [`Element`](../library/xml.etree.elementtree.md#xml.etree.ElementTree.Element) is deprecated. In a future release it will always return `True`. Prefer explicit `len(elem)` or `elem is not None` tests instead.
- [`zipimport.zipimporter.load_module()`](../library/zipimport.md#zipimport.zipimporter.load_module) is deprecated: use [`exec_module()`](../library/zipimport.md#zipimport.zipimporter.exec_module) instead.

## C API Deprecations

### Pending Removal in Python 3.14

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

### Pending Removal in Python 3.15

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

### Pending Removal in Future Versions

The following APIs are deprecated and will be removed, although there is currently no date scheduled for their removal.

- [`Py_TPFLAGS_HAVE_FINALIZE`](https://docs.python.org/3.12/c-api/typeobj.html#c.Py_TPFLAGS_HAVE_FINALIZE): Unneeded since Python 3.8.
- [`PyErr_Fetch()`](https://docs.python.org/3.12/c-api/exceptions.html#c.PyErr_Fetch): Use [`PyErr_GetRaisedException()`](https://docs.python.org/3.12/c-api/exceptions.html#c.PyErr_GetRaisedException) instead.
- [`PyErr_NormalizeException()`](https://docs.python.org/3.12/c-api/exceptions.html#c.PyErr_NormalizeException): Use [`PyErr_GetRaisedException()`](https://docs.python.org/3.12/c-api/exceptions.html#c.PyErr_GetRaisedException) instead.
- [`PyErr_Restore()`](https://docs.python.org/3.12/c-api/exceptions.html#c.PyErr_Restore): Use [`PyErr_SetRaisedException()`](https://docs.python.org/3.12/c-api/exceptions.html#c.PyErr_SetRaisedException) instead.
- [`PyModule_GetFilename()`](https://docs.python.org/3.12/c-api/module.html#c.PyModule_GetFilename): Use [`PyModule_GetFilenameObject()`](https://docs.python.org/3.12/c-api/module.html#c.PyModule_GetFilenameObject) instead.
- [`PyOS_AfterFork()`](https://docs.python.org/3.12/c-api/sys.html#c.PyOS_AfterFork): Use [`PyOS_AfterFork_Child()`](https://docs.python.org/3.12/c-api/sys.html#c.PyOS_AfterFork_Child) instead.
- [`PySlice_GetIndicesEx()`](https://docs.python.org/3.12/c-api/slice.html#c.PySlice_GetIndicesEx): Use [`PySlice_Unpack()`](https://docs.python.org/3.12/c-api/slice.html#c.PySlice_Unpack) and [`PySlice_AdjustIndices()`](https://docs.python.org/3.12/c-api/slice.html#c.PySlice_AdjustIndices) instead.
- `PyUnicode_AsDecodedObject()`: Use [`PyCodec_Decode()`](https://docs.python.org/3.12/c-api/codec.html#c.PyCodec_Decode) instead.
- `PyUnicode_AsDecodedUnicode()`: Use [`PyCodec_Decode()`](https://docs.python.org/3.12/c-api/codec.html#c.PyCodec_Decode) instead.
- `PyUnicode_AsEncodedObject()`: Use [`PyCodec_Encode()`](https://docs.python.org/3.12/c-api/codec.html#c.PyCodec_Encode) instead.
- `PyUnicode_AsEncodedUnicode()`: Use [`PyCodec_Encode()`](https://docs.python.org/3.12/c-api/codec.html#c.PyCodec_Encode) instead.
- [`PyUnicode_READY()`](https://docs.python.org/3.12/c-api/unicode.html#c.PyUnicode_READY): Unneeded since Python 3.12
- `PyErr_Display()`: Use [`PyErr_DisplayException()`](https://docs.python.org/3.12/c-api/exceptions.html#c.PyErr_DisplayException) instead.
- `_PyErr_ChainExceptions()`: Use `_PyErr_ChainExceptions1()` instead.
- `PyBytesObject.ob_shash` member: call [`PyObject_Hash()`](https://docs.python.org/3.12/c-api/object.html#c.PyObject_Hash) instead.
- `PyDictObject.ma_version_tag` member.
- Thread Local Storage (TLS) API:
  - [`PyThread_create_key()`](https://docs.python.org/3.12/c-api/init.html#c.PyThread_create_key): Use [`PyThread_tss_alloc()`](https://docs.python.org/3.12/c-api/init.html#c.PyThread_tss_alloc) instead.
  - [`PyThread_delete_key()`](https://docs.python.org/3.12/c-api/init.html#c.PyThread_delete_key): Use [`PyThread_tss_free()`](https://docs.python.org/3.12/c-api/init.html#c.PyThread_tss_free) instead.
  - [`PyThread_set_key_value()`](https://docs.python.org/3.12/c-api/init.html#c.PyThread_set_key_value): Use [`PyThread_tss_set()`](https://docs.python.org/3.12/c-api/init.html#c.PyThread_tss_set) instead.
  - [`PyThread_get_key_value()`](https://docs.python.org/3.12/c-api/init.html#c.PyThread_get_key_value): Use [`PyThread_tss_get()`](https://docs.python.org/3.12/c-api/init.html#c.PyThread_tss_get) instead.
  - [`PyThread_delete_key_value()`](https://docs.python.org/3.12/c-api/init.html#c.PyThread_delete_key_value): Use [`PyThread_tss_delete()`](https://docs.python.org/3.12/c-api/init.html#c.PyThread_tss_delete) instead.
  - [`PyThread_ReInitTLS()`](https://docs.python.org/3.12/c-api/init.html#c.PyThread_ReInitTLS): Unneeded since Python 3.7.
