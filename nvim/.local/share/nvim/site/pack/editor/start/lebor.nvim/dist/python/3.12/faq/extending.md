[3.12.16 Documentation](../index.md) » [Python Frequently Asked Questions](index.md) » Extending/Embedding FAQ

# [Extending/Embedding FAQ](#id2)

Contents

- [Extending/Embedding FAQ](#extending-embedding-faq)
  - [Can I create my own functions in C?](#can-i-create-my-own-functions-in-c)
  - [Can I create my own functions in C++?](#id1)
  - [Writing C is hard; are there any alternatives?](#writing-c-is-hard-are-there-any-alternatives)
  - [How can I execute arbitrary Python statements from C?](#how-can-i-execute-arbitrary-python-statements-from-c)
  - [How can I evaluate an arbitrary Python expression from C?](#how-can-i-evaluate-an-arbitrary-python-expression-from-c)
  - [How do I extract C values from a Python object?](#how-do-i-extract-c-values-from-a-python-object)
  - [How do I use Py_BuildValue() to create a tuple of arbitrary length?](#how-do-i-use-py-buildvalue-to-create-a-tuple-of-arbitrary-length)
  - [How do I call an object’s method from C?](#how-do-i-call-an-object-s-method-from-c)
  - [How do I catch the output from PyErr_Print() (or anything that prints to stdout/stderr)?](#how-do-i-catch-the-output-from-pyerr-print-or-anything-that-prints-to-stdout-stderr)
  - [How do I access a module written in Python from C?](#how-do-i-access-a-module-written-in-python-from-c)
  - [How do I interface to C++ objects from Python?](#how-do-i-interface-to-c-objects-from-python)
  - [I added a module using the Setup file and the make fails; why?](#i-added-a-module-using-the-setup-file-and-the-make-fails-why)
  - [How do I debug an extension?](#how-do-i-debug-an-extension)
  - [I want to compile a Python module on my Linux system, but some files are missing. Why?](#i-want-to-compile-a-python-module-on-my-linux-system-but-some-files-are-missing-why)
  - [How do I tell “incomplete input” from “invalid input”?](#how-do-i-tell-incomplete-input-from-invalid-input)
  - [How do I find undefined g++ symbols \_\_builtin_new or \_\_pure_virtual?](#how-do-i-find-undefined-g-symbols-builtin-new-or-pure-virtual)
  - [Can I create an object class with some methods implemented in C and others in Python (e.g. through inheritance)?](#can-i-create-an-object-class-with-some-methods-implemented-in-c-and-others-in-python-e-g-through-inheritance)

## [Can I create my own functions in C?](#id3)

Yes, you can create built-in modules containing functions, variables, exceptions and even new types in C. This is explained in the document [Extending and Embedding the Python Interpreter](../extending/index.md#extending-index).

Most intermediate or advanced Python books will also cover this topic.

## [Can I create my own functions in C++?](#id4)

Yes, using the C compatibility features found in C++. Place `extern "C" { ... }` around the Python include files and put `extern "C"` before each function that is going to be called by the Python interpreter. Global or static C++ objects with constructors are probably not a good idea.

## [Writing C is hard; are there any alternatives?](#id5)

There are a number of alternatives to writing your own C extensions, depending on what you’re trying to do.

[Cython](https://cython.org) and its relative [Pyrex](https://www.csse.canterbury.ac.nz/greg.ewing/python/Pyrex/) are compilers that accept a slightly modified form of Python and generate the corresponding C code. Cython and Pyrex make it possible to write an extension without having to learn Python’s C API.

If you need to interface to some C or C++ library for which no Python extension currently exists, you can try wrapping the library’s data types and functions with a tool such as [SWIG](https://www.swig.org). [SIP](https://github.com/Python-SIP/sip), [CXX](https://cxx.sourceforge.net/) [Boost](https://www.boost.org/libs/python/doc/index.html), or [Weave](https://github.com/scipy/weave) are also alternatives for wrapping C++ libraries.

## [How can I execute arbitrary Python statements from C?](#id6)

The highest-level function to do this is [`PyRun_SimpleString()`](https://docs.python.org/3.12/c-api/veryhigh.html#c.PyRun_SimpleString) which takes a single string argument to be executed in the context of the module `__main__` and returns `0` for success and `-1` when an exception occurred (including [`SyntaxError`](../library/exceptions.md#SyntaxError)). If you want more control, use [`PyRun_String()`](https://docs.python.org/3.12/c-api/veryhigh.html#c.PyRun_String); see the source for [`PyRun_SimpleString()`](https://docs.python.org/3.12/c-api/veryhigh.html#c.PyRun_SimpleString) in `Python/pythonrun.c`.

## [How can I evaluate an arbitrary Python expression from C?](#id7)

Call the function [`PyRun_String()`](https://docs.python.org/3.12/c-api/veryhigh.html#c.PyRun_String) from the previous question with the start symbol [`Py_eval_input`](https://docs.python.org/3.12/c-api/veryhigh.html#c.Py_eval_input); it parses an expression, evaluates it and returns its value.

## [How do I extract C values from a Python object?](#id8)

That depends on the object’s type. If it’s a tuple, [`PyTuple_Size()`](https://docs.python.org/3.12/c-api/tuple.html#c.PyTuple_Size) returns its length and [`PyTuple_GetItem()`](https://docs.python.org/3.12/c-api/tuple.html#c.PyTuple_GetItem) returns the item at a specified index. Lists have similar functions, [`PyList_Size()`](https://docs.python.org/3.12/c-api/list.html#c.PyList_Size) and [`PyList_GetItem()`](https://docs.python.org/3.12/c-api/list.html#c.PyList_GetItem).

For bytes, [`PyBytes_Size()`](https://docs.python.org/3.12/c-api/bytes.html#c.PyBytes_Size) returns its length and [`PyBytes_AsStringAndSize()`](https://docs.python.org/3.12/c-api/bytes.html#c.PyBytes_AsStringAndSize) provides a pointer to its value and its length. Note that Python bytes objects may contain null bytes so C’s `strlen()` should not be used.

To test the type of an object, first make sure it isn’t `NULL`, and then use [`PyBytes_Check()`](https://docs.python.org/3.12/c-api/bytes.html#c.PyBytes_Check), [`PyTuple_Check()`](https://docs.python.org/3.12/c-api/tuple.html#c.PyTuple_Check), [`PyList_Check()`](https://docs.python.org/3.12/c-api/list.html#c.PyList_Check), etc.

There is also a high-level API to Python objects which is provided by the so-called ‘abstract’ interface – read `Include/abstract.h` for further details. It allows interfacing with any kind of Python sequence using calls like [`PySequence_Length()`](https://docs.python.org/3.12/c-api/sequence.html#c.PySequence_Length), [`PySequence_GetItem()`](https://docs.python.org/3.12/c-api/sequence.html#c.PySequence_GetItem), etc. as well as many other useful protocols such as numbers ([`PyNumber_Index()`](https://docs.python.org/3.12/c-api/number.html#c.PyNumber_Index) et al.) and mappings in the PyMapping APIs.

## [How do I use Py_BuildValue() to create a tuple of arbitrary length?](#id9)

You can’t. Use [`PyTuple_Pack()`](https://docs.python.org/3.12/c-api/tuple.html#c.PyTuple_Pack) instead.

## [How do I call an object’s method from C?](#id10)

The [`PyObject_CallMethod()`](https://docs.python.org/3.12/c-api/call.html#c.PyObject_CallMethod) function can be used to call an arbitrary method of an object. The parameters are the object, the name of the method to call, a format string like that used with [`Py_BuildValue()`](https://docs.python.org/3.12/c-api/arg.html#c.Py_BuildValue), and the argument values:

```c
PyObject *
PyObject_CallMethod(PyObject *object, const char *method_name,
                    const char *arg_format, ...);
```

This works for any object that has methods – whether built-in or user-defined. You are responsible for eventually [`Py_DECREF()`](https://docs.python.org/3.12/c-api/refcounting.html#c.Py_DECREF)‘ing the return value.

To call, e.g., a file object’s “seek” method with arguments 10, 0 (assuming the file object pointer is “f”):

```c
res = PyObject_CallMethod(f, "seek", "(ii)", 10, 0);
if (res == NULL) {
        ... an exception occurred ...
}
else {
        Py_DECREF(res);
}
```

Note that since [`PyObject_CallObject()`](https://docs.python.org/3.12/c-api/call.html#c.PyObject_CallObject) *always* wants a tuple for the argument list, to call a function without arguments, pass “()” for the format, and to call a function with one argument, surround the argument in parentheses, e.g. “(i)”.

## [How do I catch the output from PyErr_Print() (or anything that prints to stdout/stderr)?](#id11)

In Python code, define an object that supports the `write()` method. Assign this object to [`sys.stdout`](../library/sys.md#sys.stdout) and [`sys.stderr`](../library/sys.md#sys.stderr). Call print_error, or just allow the standard traceback mechanism to work. Then, the output will go wherever your `write()` method sends it.

The easiest way to do this is to use the [`io.StringIO`](../library/io.md#io.StringIO) class:

```python
>>> import io, sys
>>> sys.stdout = io.StringIO()
>>> print('foo')
>>> print('hello world!')
>>> sys.stderr.write(sys.stdout.getvalue())
foo
hello world!
```

A custom object to do the same would look like this:

```python
>>> import io, sys
>>> class StdoutCatcher(io.TextIOBase):
...     def __init__(self):
...         self.data = []
...     def write(self, stuff):
...         self.data.append(stuff)
...
>>> import sys
>>> sys.stdout = StdoutCatcher()
>>> print('foo')
>>> print('hello world!')
>>> sys.stderr.write(''.join(sys.stdout.data))
foo
hello world!
```

## [How do I access a module written in Python from C?](#id12)

You can get a pointer to the module object as follows:

```c
module = PyImport_ImportModule("<modulename>");
```

If the module hasn’t been imported yet (i.e. it is not yet present in [`sys.modules`](../library/sys.md#sys.modules)), this initializes the module; otherwise it simply returns the value of `sys.modules["<modulename>"]`. Note that it doesn’t enter the module into any namespace – it only ensures it has been initialized and is stored in [`sys.modules`](../library/sys.md#sys.modules).

You can then access the module’s attributes (i.e. any name defined in the module) as follows:

```c
attr = PyObject_GetAttrString(module, "<attrname>");
```

Calling [`PyObject_SetAttrString()`](https://docs.python.org/3.12/c-api/object.html#c.PyObject_SetAttrString) to assign to variables in the module also works.

## [How do I interface to C++ objects from Python?](#id13)

Depending on your requirements, there are many approaches. To do this manually, begin by reading [the “Extending and Embedding” document](../extending/index.md#extending-index). Realize that for the Python run-time system, there isn’t a whole lot of difference between C and C++ – so the strategy of building a new Python type around a C structure (pointer) type will also work for C++ objects.

For C++ libraries, see [Writing C is hard; are there any alternatives?](#c-wrapper-software).

## [I added a module using the Setup file and the make fails; why?](#id14)

Setup must end in a newline, if there is no newline there, the build process fails. (Fixing this requires some ugly shell script hackery, and this bug is so minor that it doesn’t seem worth the effort.)

## [How do I debug an extension?](#id15)

When using GDB with dynamically loaded extensions, you can’t set a breakpoint in your extension until your extension is loaded.

In your `.gdbinit` file (or interactively), add the command:

```text
br _PyImport_LoadDynamicModule
```

Then, when you run GDB:

```console
$ gdb /local/bin/python
gdb) run myscript.py
gdb) continue # repeat until your extension is loaded
gdb) finish   # so that your extension is loaded
gdb) br myfunction.c:50
gdb) continue
```

## [I want to compile a Python module on my Linux system, but some files are missing. Why?](#id16)

Most packaged versions of Python omit some files required for compiling Python extensions.

For Red Hat, install the python3-devel RPM to get the necessary files.

For Debian, run `apt-get install python3-dev`.

## [How do I tell “incomplete input” from “invalid input”?](#id17)

Sometimes you want to emulate the Python interactive interpreter’s behavior, where it gives you a continuation prompt when the input is incomplete (e.g. you typed the start of an “if” statement or you didn’t close your parentheses or triple string quotes), but it gives you a syntax error message immediately when the input is invalid.

In Python you can use the [`codeop`](../library/codeop.md#module-codeop) module, which approximates the parser’s behavior sufficiently. IDLE uses this, for example.

The easiest way to do it in C is to call [`PyRun_InteractiveLoop()`](https://docs.python.org/3.12/c-api/veryhigh.html#c.PyRun_InteractiveLoop) (perhaps in a separate thread) and let the Python interpreter handle the input for you. You can also set the [`PyOS_ReadlineFunctionPointer()`](https://docs.python.org/3.12/c-api/veryhigh.html#c.PyOS_ReadlineFunctionPointer) to point at your custom input function. See `Modules/readline.c` and `Parser/myreadline.c` for more hints.

## [How do I find undefined g++ symbols \_\_builtin_new or \_\_pure_virtual?](#id18)

To dynamically load g++ extension modules, you must recompile Python, relink it using g++ (change LINKCC in the Python Modules Makefile), and link your extension module using g++ (e.g., `g++ -shared -o mymodule.so mymodule.o`).

## [Can I create an object class with some methods implemented in C and others in Python (e.g. through inheritance)?](#id19)

Yes, you can inherit from built-in classes such as [`int`](../library/functions.md#int), [`list`](../library/stdtypes.md#list), [`dict`](../library/stdtypes.md#dict), etc.

The Boost Python Library (BPL, [https://www.boost.org/libs/python/doc/index.html](https://www.boost.org/libs/python/doc/index.html)) provides a way of doing this from C++ (i.e. you can inherit from an extension class written in C++ using the BPL).
