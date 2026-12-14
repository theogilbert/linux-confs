[3.12.16 Documentation](../index.md) » [Python Frequently Asked Questions](index.md) » Graphic User Interface FAQ

# [Graphic User Interface FAQ](#id1)

Contents

- [Graphic User Interface FAQ](#graphic-user-interface-faq)
  - [General GUI Questions](#general-gui-questions)
  - [What GUI toolkits exist for Python?](#what-gui-toolkits-exist-for-python)
  - [Tkinter questions](#tkinter-questions)
    - [How do I freeze Tkinter applications?](#how-do-i-freeze-tkinter-applications)
    - [Can I have Tk events handled while waiting for I/O?](#can-i-have-tk-events-handled-while-waiting-for-i-o)
    - [I can’t get key bindings to work in Tkinter: why?](#i-can-t-get-key-bindings-to-work-in-tkinter-why)

## [General GUI Questions](#id2)

## [What GUI toolkits exist for Python?](#id3)

Standard builds of Python include an object-oriented interface to the Tcl/Tk widget set, called [tkinter](../library/tk.md#tkinter). This is probably the easiest to install (since it comes included with most [binary distributions](https://www.python.org/downloads/) of Python) and use. For more info about Tk, including pointers to the source, see the [Tcl/Tk home page](https://www.tcl.tk). Tcl/Tk is fully portable to the macOS, Windows, and Unix platforms.

Depending on what platform(s) you are aiming at, there are also several alternatives. A [list of cross-platform](https://wiki.python.org/moin/GuiProgramming#Cross-Platform_Frameworks) and [platform-specific](https://wiki.python.org/moin/GuiProgramming#Platform-specific_Frameworks) GUI frameworks can be found on the python wiki.

## [Tkinter questions](#id4)

### [How do I freeze Tkinter applications?](#id5)

Freeze is a tool to create stand-alone applications. When freezing Tkinter applications, the applications will not be truly stand-alone, as the application will still need the Tcl and Tk libraries.

One solution is to ship the application with the Tcl and Tk libraries, and point to them at run-time using the `TCL_LIBRARY` and `TK_LIBRARY` environment variables.

To get truly stand-alone applications, the Tcl scripts that form the library have to be integrated into the application as well. One tool supporting that is SAM (stand-alone modules), which is part of the Tix distribution ([https://tix.sourceforge.net/](https://tix.sourceforge.net/)).

Build Tix with SAM enabled, perform the appropriate call to `Tclsam_init()`, etc. inside Python’s `Modules/tkappinit.c`, and link with libtclsam and libtksam (you might include the Tix libraries as well).

### [Can I have Tk events handled while waiting for I/O?](#id6)

On platforms other than Windows, yes, and you don’t even need threads! But you’ll have to restructure your I/O code a bit. Tk has the equivalent of Xt’s `XtAddInput()` call, which allows you to register a callback function which will be called from the Tk mainloop when I/O is possible on a file descriptor. See [File Handlers](../library/tkinter.md#tkinter-file-handlers).

### [I can’t get key bindings to work in Tkinter: why?](#id7)

An often-heard complaint is that event handlers [bound](../library/tkinter.md#bindings-and-events) to events with the `bind()` method don’t get handled even when the appropriate key is pressed.

The most common cause is that the widget to which the binding applies doesn’t have “keyboard focus”. Check out the Tk documentation for the focus command. Usually a widget is given the keyboard focus by clicking in it (but not for labels; see the takefocus option).
