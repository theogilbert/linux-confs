[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Interval.closed_left

# pandas.Interval.closed_left

## `Interval.closed_left`

Check if the interval is closed on the left side.

For the meaning of *closed* and *open* see [`Interval`](pandas.Interval.md#pandas.Interval).

**Returns:**

**bool**

True if the Interval is closed on the left-side.

> **See also**
>
> **[`Interval.closed_right`](pandas.Interval.closed_right.md#pandas.Interval.closed_right)**
>
> Check if the interval is closed on the right side.
>
> **[`Interval.open_left`](pandas.Interval.open_left.md#pandas.Interval.open_left)**
>
> Boolean inverse of closed_left.

**Examples**

```python
>>> iv = pd.Interval(0, 5, closed='left')
>>> iv.closed_left
True
```

```python
>>> iv = pd.Interval(0, 5, closed='right')
>>> iv.closed_left
False
```
