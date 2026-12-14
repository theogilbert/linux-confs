[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.is_monotonic_increasing

# pandas.Index.is_monotonic_increasing

## `property Index.is_monotonic_increasing`

Return a boolean if the values are equal or increasing.

**Returns:**

**bool**

> **See also**
>
> **[`Index.is_monotonic_decreasing`](pandas.Index.is_monotonic_decreasing.md#pandas.Index.is_monotonic_decreasing)**
>
> Check if the values are equal or decreasing.

**Examples**

```python
>>> pd.Index([1, 2, 3]).is_monotonic_increasing
True
>>> pd.Index([1, 2, 2]).is_monotonic_increasing
True
>>> pd.Index([1, 3, 2]).is_monotonic_increasing
False
```
