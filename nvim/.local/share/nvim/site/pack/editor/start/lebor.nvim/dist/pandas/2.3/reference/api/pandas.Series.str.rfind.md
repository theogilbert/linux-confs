[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.str.rfind

# pandas.Series.str.rfind

## `Series.str.rfind(sub, start=0, end=None)`

Return highest indexes in each strings in the Series/Index.

Each of returned indexes corresponds to the position where the substring is fully contained between \[start:end\]. Return -1 on failure. Equivalent to standard [`str.rfind()`](https://docs.python.org/3/library/stdtypes.html#str.rfind).

**Parameters:**

**sub** : str

Substring being searched.

**start** : int

Left edge index.

**end** : int

Right edge index.

**Returns:**

**Series or Index of int.**

> **See also**
>
> **[`find`](pandas.Series.str.find.md#pandas.Series.str.find)**
>
> Return lowest indexes in each strings.

**Examples**

For Series.str.find:

```python
>>> ser = pd.Series(["cow_", "duck_", "do_ve"])
>>> ser.str.find("_")
0   3
1   4
2   2
dtype: int64
```

For Series.str.rfind:

```python
>>> ser = pd.Series(["_cow_", "duck_", "do_v_e"])
>>> ser.str.rfind("_")
0   4
1   4
2   4
dtype: int64
```
