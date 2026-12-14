[3.15.3 documentation](../index.md) » [The Python standard library](index.md) » [Structured Markup Processing Tools](markup.md) » html — HyperText Markup Language support

# `html` — HyperText Markup Language support

**Source code:** [Lib/html/\_\_init\_\_.py](https://github.com/python/cpython/tree/3.15/Lib/html/__init__.py)

---

This module defines utilities to manipulate HTML.

## `html.escape(s, quote=True)`

Convert the characters `&`, `<` and `>` in string *s* to HTML-safe sequences. Use this if you need to display text that might contain such characters in HTML. If the optional flag *quote* is true (the default), the characters (`"`) and (`'`) are also translated; this helps for inclusion in an HTML attribute value delimited by quotes, as in `<a href="...">`. If *quote* is set to false, the characters (`"`) and (`'`) are not translated.

*Added in version 3.2.*

## `html.unescape(s)`

Convert all named and numeric character references (e.g. `&gt;`, `&#62;`, `&#x3e;`) in the string *s* to the corresponding Unicode characters. This function uses the rules defined by the HTML 5 standard for both valid and invalid character references, and the [`list of HTML 5 named character references`](html.entities.md#html.entities.html5).

*Added in version 3.4.*

---

Submodules in the `html` package are:

- [`html.parser`](html.parser.md#module-html.parser) – HTML/XHTML parser with lenient parsing mode
- [`html.entities`](html.entities.md#module-html.entities) – HTML entity definitions
