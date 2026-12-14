[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Period.minute

# pandas.Period.minute

## `Period.minute`

Get minute of the hour component of the Period.

**Returns:**

**int**

The minute as an integer, between 0 and 59.

> **See also**
>
> **[`Period.hour`](pandas.Period.hour.md#pandas.Period.hour)**
>
> Get the hour component of the Period.
>
> **[`Period.second`](pandas.Period.second.md#pandas.Period.second)**
>
> Get the second component of the Period.

**Examples**

```python
>>> p = pd.Period("2018-03-11 13:03:12.050000")
>>> p.minute
3
```
