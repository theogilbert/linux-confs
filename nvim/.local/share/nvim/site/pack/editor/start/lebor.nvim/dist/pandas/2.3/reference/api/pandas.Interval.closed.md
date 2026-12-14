[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Interval.closed

# pandas.Interval.closed

## `Interval.closed`

String describing the inclusive side the intervals.

Either `left`, `right`, `both` or `neither`.

**Examples**

```python
>>> interval = pd.Interval(left=1, right=2, closed='left')
>>> interval
Interval(1, 2, closed='left')
>>> interval.closed
'left'
```
