[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Interval.open_left

# pandas.Interval.open_left

## `Interval.open_left`

Check if the interval is open on the left side.

For the meaning of *closed* and *open* see [`Interval`](pandas.Interval.md#pandas.Interval).

**Returns:**

**bool**

True if the Interval is not closed on the left-side.

> **See also**
>
> **[`Interval.open_right`](pandas.Interval.open_right.md#pandas.Interval.open_right)**
>
> Check if the interval is open on the right side.
>
> **[`Interval.closed_left`](pandas.Interval.closed_left.md#pandas.Interval.closed_left)**
>
> Boolean inverse of open_left.

**Examples**

```python
>>> iv = pd.Interval(0, 5, closed='neither')
>>> iv.open_left
True
```

```python
>>> iv = pd.Interval(0, 5, closed='both')
>>> iv.open_left
False
```
