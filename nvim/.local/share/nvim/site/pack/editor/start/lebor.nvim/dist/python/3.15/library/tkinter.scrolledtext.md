[3.15.3 documentation](../index.md) » [The Python standard library](index.md) » [Graphical user interfaces with Tk](tk.md) » tkinter.scrolledtext — Scrolled text widget

# `tkinter.scrolledtext` — Scrolled text widget

**Source code:** [Lib/tkinter/scrolledtext.py](https://github.com/python/cpython/tree/3.15/Lib/tkinter/scrolledtext.py)

---

The `tkinter.scrolledtext` module provides a class of the same name which implements a basic text widget which has a vertical scroll bar configured to do the “right thing.” Using the [`ScrolledText`](#tkinter.scrolledtext.ScrolledText) class is a lot easier than setting up a text widget and scroll bar directly.

The text widget and scrollbar are packed together in a [`Frame`](tkinter.md#tkinter.Frame), and the methods of the [`Pack`](tkinter.md#tkinter.Pack), [`Grid`](tkinter.md#tkinter.Grid) and [`Place`](tkinter.md#tkinter.Place) geometry managers are acquired from the `Frame` object. This allows the [`ScrolledText`](#tkinter.scrolledtext.ScrolledText) widget to be used directly to achieve most normal geometry management behavior.

Should more specific control be necessary, the following attributes are available:

## `class tkinter.scrolledtext.ScrolledText(master=None, **kw)`

### `frame`

The frame which surrounds the text and scroll bar widgets.

### `vbar`

The scroll bar widget.
