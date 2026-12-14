[3.15.3 documentation](../index.md) » Pending removal in Python 3.17

# Pending removal in Python 3.17

- [`datetime`](../library/datetime.md#module-datetime):
  - [`strptime()`](../library/datetime.md#datetime.datetime.strptime) calls using a format string containing `%e` (day of month) without a year. This has been deprecated since Python 3.15. (Contributed by Stan Ulbrych in [gh-70647](https://github.com/python/cpython/issues/70647).)
- [`collections.abc`](../library/collections.abc.md#module-collections.abc):
  - [`collections.abc.ByteString`](../library/collections.abc.md#collections.abc.ByteString) is scheduled for removal in Python 3.17.

    Use `isinstance(obj, collections.abc.Buffer)` to test if `obj` implements the [buffer protocol](https://docs.python.org/3.15/c-api/buffer.html#bufferobjects) at runtime. For use in type annotations, either use [`Buffer`](../library/collections.abc.md#collections.abc.Buffer) or a union that explicitly specifies the types your code supports (e.g., `bytes | bytearray | memoryview`).

    `ByteString` was originally intended to be an abstract class that would serve as a supertype of both [`bytes`](../builtins/stdtypes.md#bytes) and [`bytearray`](../builtins/stdtypes.md#bytearray). However, since the ABC never had any methods, knowing that an object was an instance of `ByteString` never actually told you anything useful about the object. Other common buffer types such as [`memoryview`](../builtins/stdtypes.md#memoryview) were also never understood as subtypes of `ByteString` (either at runtime or by static type checkers).

    See [**PEP 688**](https://peps.python.org/pep-0688/#current-options) for more details. (Contributed by Shantanu Jain in [gh-91896](https://github.com/python/cpython/issues/91896).)
- [`encodings`](../library/codecs.md#module-encodings):
  - Passing non-ascii *encoding* names to [`encodings.normalize_encoding()`](../library/codecs.md#encodings.normalize_encoding) is deprecated and scheduled for removal in Python 3.17. (Contributed by Stan Ulbrych in [gh-136702](https://github.com/python/cpython/issues/136702).)
- [`profile`](../library/profile.md#module-profile):
  - The `profile` module is deprecated and will be removed in Python 3.17. Use [`profiling.tracing`](../library/profiling.tracing.md#module-profiling.tracing) instead, which provides a compatible API. See [**PEP 799**](https://peps.python.org/pep-0799/) for details. (Contributed by Pablo Galindo and László Kiss Kollár in [gh-138122](https://github.com/python/cpython/issues/138122).)
- [`webbrowser`](../library/webbrowser.md#module-webbrowser):
  - `webbrowser.MacOSXOSAScript` is deprecated in favour of `webbrowser.MacOS`. ([gh-137586](https://github.com/python/cpython/issues/137586))
- [`typing`](../library/typing.md#module-typing):
  - Before Python 3.14, old-style unions were implemented using the private class `typing._UnionGenericAlias`. This class is no longer needed for the implementation, but it has been retained for backward compatibility, with removal scheduled for Python 3.17. Users should use documented introspection helpers like [`typing.get_origin()`](../library/typing.md#typing.get_origin) and [`typing.get_args()`](../library/typing.md#typing.get_args) instead of relying on private implementation details.
  - [`typing.ByteString`](../library/typing.md#typing.ByteString), deprecated since Python 3.9, is scheduled for removal in Python 3.17.

    Use `isinstance(obj, collections.abc.Buffer)` to test if `obj` implements the [buffer protocol](https://docs.python.org/3.15/c-api/buffer.html#bufferobjects) at runtime. For use in type annotations, either use [`Buffer`](../library/collections.abc.md#collections.abc.Buffer) or a union that explicitly specifies the types your code supports (e.g., `bytes | bytearray | memoryview`).

    `ByteString` was originally intended to be an abstract class that would serve as a supertype of both [`bytes`](../builtins/stdtypes.md#bytes) and [`bytearray`](../builtins/stdtypes.md#bytearray). However, since the ABC never had any methods, knowing that an object was an instance of `ByteString` never actually told you anything useful about the object. Other common buffer types such as [`memoryview`](../builtins/stdtypes.md#memoryview) were also never understood as subtypes of `ByteString` (either at runtime or by static type checkers).

    See [**PEP 688**](https://peps.python.org/pep-0688/#current-options) for more details. (Contributed by Shantanu Jain in [gh-91896](https://github.com/python/cpython/issues/91896).)
- [`tkinter`](../library/tkinter.md#module-tkinter):
  - The `tkinter.Variable` methods `trace_variable()`, `trace()` (an alias of `trace_variable()`), `trace_vdelete()` and `trace_vinfo()`, deprecated since Python 3.14, are scheduled for removal in Python 3.17. Use `trace_add()`, `trace_remove()` and `trace_info()` instead. (Contributed by Serhiy Storchaka in [gh-120220](https://github.com/python/cpython/issues/120220).)
