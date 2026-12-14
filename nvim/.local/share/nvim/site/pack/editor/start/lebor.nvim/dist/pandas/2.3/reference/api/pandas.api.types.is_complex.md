[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.api.types.is_complex

# pandas.api.types.is_complex

## `pandas.api.types.is_complex(obj)`

Return True if given object is complex.

**Returns:**

**bool**

**Examples**

```python
>>> pd.api.types.is_complex(1 + 1j)
True
```

```python
>>> pd.api.types.is_complex(1)
False
```
