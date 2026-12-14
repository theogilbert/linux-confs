[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Interval.closed_right

# pandas.Interval.closed_right

## `Interval.closed_right`

Check if the interval is closed on the right side.

For the meaning of *closed* and *open* see [`Interval`](pandas.Interval.md#pandas.Interval).

**Returns:**

**bool**

True if the Interval is closed on the left-side.

> **See also**
>
> **[`Interval.closed_left`](pandas.Interval.closed_left.md#pandas.Interval.closed_left)**
>
> Check if the interval is closed on the left side.
>
> **[`Interval.open_right`](pandas.Interval.open_right.md#pandas.Interval.open_right)**
>
> Boolean inverse of closed_right.

**Examples**

```python
>>> iv = pd.Interval(0, 5, closed='both')
>>> iv.closed_right
True
```

```python
>>> iv = pd.Interval(0, 5, closed='left')
>>> iv.closed_right
False
```
