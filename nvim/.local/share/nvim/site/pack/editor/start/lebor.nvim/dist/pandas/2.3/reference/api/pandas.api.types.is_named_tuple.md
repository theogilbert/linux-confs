[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.api.types.is_named_tuple

# pandas.api.types.is_named_tuple

## `pandas.api.types.is_named_tuple(obj)`

Check if the object is a named tuple.

**Parameters:**

**obj** : The object to check

**Returns:**

**bool**

Whether *obj* is a named tuple.

**Examples**

```python
>>> from collections import namedtuple
>>> from pandas.api.types import is_named_tuple
>>> Point = namedtuple("Point", ["x", "y"])
>>> p = Point(1, 2)
>>>
>>> is_named_tuple(p)
True
>>> is_named_tuple((1, 2))
False
```
