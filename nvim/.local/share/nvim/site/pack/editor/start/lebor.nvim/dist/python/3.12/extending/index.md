[3.12.16 Documentation](../index.md) » Extending and Embedding the Python Interpreter

# Extending and Embedding the Python Interpreter

This document describes how to write modules in C or C++ to extend the Python interpreter with new modules. Those modules can not only define new functions but also new object types and their methods. The document also describes how to embed the Python interpreter in another application, for use as an extension language. Finally, it shows how to compile and link extension modules so that they can be loaded dynamically (at run time) into the interpreter, if the underlying operating system supports this feature.

This document assumes basic knowledge about Python. For an informal introduction to the language, see [The Python Tutorial](../tutorial/index.md#tutorial-index). [The Python Language Reference](../reference/index.md#reference-index) gives a more formal definition of the language. [The Python Standard Library](../library/index.md#library-index) documents the existing object types, functions and modules (both built-in and written in Python) that give the language its wide application range.

For a detailed description of the whole Python/C API, see the separate [Python/C API Reference Manual](https://docs.python.org/3.12/c-api/index.html#c-api-index).

## Recommended third party tools

This guide only covers the basic tools for creating extensions provided as part of this version of CPython. Third party tools like [Cython](https://cython.org/), [cffi](https://cffi.readthedocs.io), [SWIG](https://www.swig.org) and [Numba](https://numba.pydata.org/) offer both simpler and more sophisticated approaches to creating C and C++ extensions for Python.

> **See also**
>
> **[Python Packaging User Guide: Binary Extensions](https://packaging.python.org/guides/packaging-binary-extensions/)**
>
> The Python Packaging User Guide not only covers several available tools that simplify the creation of binary extensions, but also discusses the various reasons why creating an extension module may be desirable in the first place.

## Creating extensions without third party tools

This section of the guide covers creating C and C++ extensions without assistance from third party tools. It is intended primarily for creators of those tools, rather than being a recommended way to create your own C extensions.

- [1. Extending Python with C or C++](extending.md)
  - [1.1. A Simple Example](extending.md#a-simple-example)
  - [1.2. Intermezzo: Errors and Exceptions](extending.md#intermezzo-errors-and-exceptions)
  - [1.3. Back to the Example](extending.md#back-to-the-example)
  - [1.4. The Module’s Method Table and Initialization Function](extending.md#the-module-s-method-table-and-initialization-function)
  - [1.5. Compilation and Linkage](extending.md#compilation-and-linkage)
  - [1.6. Calling Python Functions from C](extending.md#calling-python-functions-from-c)
  - [1.7. Extracting Parameters in Extension Functions](extending.md#extracting-parameters-in-extension-functions)
  - [1.8. Keyword Parameters for Extension Functions](extending.md#keyword-parameters-for-extension-functions)
  - [1.9. Building Arbitrary Values](extending.md#building-arbitrary-values)
  - [1.10. Reference Counts](extending.md#reference-counts)
  - [1.11. Writing Extensions in C++](extending.md#writing-extensions-in-c)
  - [1.12. Providing a C API for an Extension Module](extending.md#providing-a-c-api-for-an-extension-module)
- [2. Defining Extension Types: Tutorial](newtypes_tutorial.md)
  - [2.1. The Basics](newtypes_tutorial.md#the-basics)
  - [2.2. Adding data and methods to the Basic example](newtypes_tutorial.md#adding-data-and-methods-to-the-basic-example)
  - [2.3. Providing finer control over data attributes](newtypes_tutorial.md#providing-finer-control-over-data-attributes)
  - [2.4. Supporting cyclic garbage collection](newtypes_tutorial.md#supporting-cyclic-garbage-collection)
  - [2.5. Subclassing other types](newtypes_tutorial.md#subclassing-other-types)
- [3. Defining Extension Types: Assorted Topics](newtypes.md)
  - [3.1. Finalization and De-allocation](newtypes.md#finalization-and-de-allocation)
  - [3.2. Object Presentation](newtypes.md#object-presentation)
  - [3.3. Attribute Management](newtypes.md#attribute-management)
  - [3.4. Object Comparison](newtypes.md#object-comparison)
  - [3.5. Abstract Protocol Support](newtypes.md#abstract-protocol-support)
  - [3.6. Weak Reference Support](newtypes.md#weak-reference-support)
  - [3.7. More Suggestions](newtypes.md#more-suggestions)
- [4. Building C and C++ Extensions](building.md)
  - [4.1. Building C and C++ Extensions with setuptools](building.md#building-c-and-c-extensions-with-setuptools)
- [5. Building C and C++ Extensions on Windows](windows.md)
  - [5.1. A Cookbook Approach](windows.md#a-cookbook-approach)
  - [5.2. Differences Between Unix and Windows](windows.md#differences-between-unix-and-windows)
  - [5.3. Using DLLs in Practice](windows.md#using-dlls-in-practice)

## Embedding the CPython runtime in a larger application

Sometimes, rather than creating an extension that runs inside the Python interpreter as the main application, it is desirable to instead embed the CPython runtime inside a larger application. This section covers some of the details involved in doing that successfully.

- [1. Embedding Python in Another Application](embedding.md)
  - [1.1. Very High Level Embedding](embedding.md#very-high-level-embedding)
  - [1.2. Beyond Very High Level Embedding: An overview](embedding.md#beyond-very-high-level-embedding-an-overview)
  - [1.3. Pure Embedding](embedding.md#pure-embedding)
  - [1.4. Extending Embedded Python](embedding.md#extending-embedded-python)
  - [1.5. Embedding Python in C++](embedding.md#embedding-python-in-c)
  - [1.6. Compiling and Linking under Unix-like systems](embedding.md#compiling-and-linking-under-unix-like-systems)
