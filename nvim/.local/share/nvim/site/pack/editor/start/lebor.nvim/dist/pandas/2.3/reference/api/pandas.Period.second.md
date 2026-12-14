[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Period.second

# pandas.Period.second

## `Period.second`

Get the second component of the Period.

**Returns:**

**int**

The second of the Period (ranges from 0 to 59).

> **See also**
>
> **[`Period.hour`](pandas.Period.hour.md#pandas.Period.hour)**
>
> Get the hour component of the Period.
>
> **[`Period.minute`](pandas.Period.minute.md#pandas.Period.minute)**
>
> Get the minute component of the Period.

**Examples**

```python
>>> p = pd.Period("2018-03-11 13:03:12.050000")
>>> p.second
12
```
