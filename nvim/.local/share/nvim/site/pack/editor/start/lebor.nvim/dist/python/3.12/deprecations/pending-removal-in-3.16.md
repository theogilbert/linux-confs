[3.12.16 Documentation](../index.md) » Pending Removal in Python 3.16

# Pending Removal in Python 3.16

- The import system:
  - Setting [`__loader__`](../reference/datamodel.md#module.__loader__) on a module while failing to set [`__spec__.loader`](../library/importlib.md#importlib.machinery.ModuleSpec.loader) is deprecated. In Python 3.16, `__loader__` will cease to be set or taken into consideration by the import system or the standard library.
- [`array`](../library/array.md#module-array): [`array.array`](../library/array.md#array.array) `'u'` type (`wchar_t`): use the `'w'` type instead (`Py_UCS4`).
- [`builtins`](../library/builtins.md#module-builtins): `~bool`, bitwise inversion on bool.
- [`symtable`](../library/symtable.md#module-symtable): Deprecate [`symtable.Class.get_methods()`](../library/symtable.md#symtable.Class.get_methods) due to the lack of interest. (Contributed by Bénédikt Tran in [gh-119698](https://github.com/python/cpython/issues/119698).)
