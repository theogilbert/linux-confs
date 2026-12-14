[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.api.types.is_number

# pandas.api.types.is_number

## `pandas.api.types.is_number(obj)`

Check if the object is a number.

Returns True when the object is a number, and False if is not.

**Parameters:**

**obj** : any type

The object to check if is a number.

**Returns:**

**bool**

Whether *obj* is a number or not.

> **See also**
>
> **`api.types.is_integer`**
>
> Checks a subgroup of numbers.

**Examples**

```python
>>> from pandas.api.types import is_number
>>> is_number(1)
True
>>> is_number(7.15)
True
```

Booleans are valid because they are int subclass.

```python
>>> is_number(False)
True
```

```python
>>> is_number("foo")
False
>>> is_number("5")
False
```
