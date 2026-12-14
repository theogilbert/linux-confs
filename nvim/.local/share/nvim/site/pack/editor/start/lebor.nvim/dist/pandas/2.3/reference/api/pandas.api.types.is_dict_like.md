[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.api.types.is_dict_like

# pandas.api.types.is_dict_like

## `pandas.api.types.is_dict_like(obj)`

Check if the object is dict-like.

**Parameters:**

**obj** : The object to check

**Returns:**

**bool**

Whether *obj* has dict-like properties.

**Examples**

```python
>>> from pandas.api.types import is_dict_like
>>> is_dict_like({1: 2})
True
>>> is_dict_like([1, 2, 3])
False
>>> is_dict_like(dict)
False
>>> is_dict_like(dict())
True
```
