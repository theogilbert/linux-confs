[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.api.types.pandas_dtype

# pandas.api.types.pandas_dtype

## `pandas.api.types.pandas_dtype(dtype)`

Convert input into a pandas only dtype object or a numpy dtype object.

**Parameters:**

**dtype** : object to be converted

**Returns:**

**np.dtype or a pandas dtype**

**Raises:**

**TypeError if not a dtype**

**Examples**

```python
>>> pd.api.types.pandas_dtype(int)
dtype('int64')
```
