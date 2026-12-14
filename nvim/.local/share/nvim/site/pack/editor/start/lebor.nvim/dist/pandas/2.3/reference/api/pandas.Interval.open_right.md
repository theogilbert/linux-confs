[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Interval.open_right

# pandas.Interval.open_right

## `Interval.open_right`

Check if the interval is open on the right side.

For the meaning of *closed* and *open* see [`Interval`](pandas.Interval.md#pandas.Interval).

**Returns:**

**bool**

True if the Interval is not closed on the left-side.

> **See also**
>
> **[`Interval.open_left`](pandas.Interval.open_left.md#pandas.Interval.open_left)**
>
> Check if the interval is open on the left side.
>
> **[`Interval.closed_right`](pandas.Interval.closed_right.md#pandas.Interval.closed_right)**
>
> Boolean inverse of open_right.

**Examples**

```python
>>> iv = pd.Interval(0, 5, closed='left')
>>> iv.open_right
True
```

```python
>>> iv = pd.Interval(0, 5)
>>> iv.open_right
False
```
