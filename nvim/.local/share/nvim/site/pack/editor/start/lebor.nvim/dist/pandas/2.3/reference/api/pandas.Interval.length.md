[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Interval.length

# pandas.Interval.length

## `Interval.length`

Return the length of the Interval.

> **See also**
>
> **[`Interval.is_empty`](pandas.Interval.is_empty.md#pandas.Interval.is_empty)**
>
> Indicates if an interval contains no points.

**Examples**

```python
>>> interval = pd.Interval(left=1, right=2, closed='left')
>>> interval
Interval(1, 2, closed='left')
>>> interval.length
1
```
