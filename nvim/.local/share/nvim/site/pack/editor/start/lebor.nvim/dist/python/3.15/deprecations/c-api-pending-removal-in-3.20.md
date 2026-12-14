[3.15.3 documentation](../index.md) » Pending removal in Python 3.20

# Pending removal in Python 3.20

- `_PyObject_CallMethodId()`, `_PyObject_GetAttrId()` and `_PyUnicode_FromId()` are deprecated since 3.15 and will be removed in 3.20. Instead, use [`PyUnicode_InternFromString()`](https://docs.python.org/3.15/c-api/unicode.html#c.PyUnicode_InternFromString) and cache the result in the module state, then call [`PyObject_CallMethod()`](https://docs.python.org/3.15/c-api/call.html#c.PyObject_CallMethod) or [`PyObject_GetAttr()`](https://docs.python.org/3.15/c-api/object.html#c.PyObject_GetAttr). (Contributed by Victor Stinner in [gh-141049](https://github.com/python/cpython/issues/141049).)
- The `cval` field in [`PyComplexObject`](https://docs.python.org/3.15/c-api/complex.html#c.PyComplexObject) ([gh-128813](https://github.com/python/cpython/issues/128813)). Use [`PyComplex_AsCComplex()`](https://docs.python.org/3.15/c-api/complex.html#c.PyComplex_AsCComplex) and [`PyComplex_FromCComplex()`](https://docs.python.org/3.15/c-api/complex.html#c.PyComplex_FromCComplex) to convert a Python complex number to/from the C [`Py_complex`](https://docs.python.org/3.15/c-api/complex.html#c.Py_complex) representation.
- Macros `Py_MATH_PIl` and `Py_MATH_El`.
