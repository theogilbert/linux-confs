[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.Index.is_monotonic_decreasing

# pandas.Index.is_monotonic_decreasing

## `property Index.is_monotonic_decreasing`

Return a boolean if the values are equal or decreasing.

**Returns:**

**bool**

> **See also**
>
> **[`Index.is_monotonic_increasing`](pandas.Index.is_monotonic_increasing.md#pandas.Index.is_monotonic_increasing)**
>
> Check if the values are equal or increasing.

**Examples**

```python
>>> pd.Index([3, 2, 1]).is_monotonic_decreasing
True
>>> pd.Index([3, 2, 2]).is_monotonic_decreasing
True
>>> pd.Index([3, 1, 2]).is_monotonic_decreasing
False
```
