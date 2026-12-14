[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Period.hour

# pandas.Period.hour

## `Period.hour`

Get the hour of the day component of the Period.

**Returns:**

**int**

The hour as an integer, between 0 and 23.

> **See also**
>
> **[`Period.second`](pandas.Period.second.md#pandas.Period.second)**
>
> Get the second component of the Period.
>
> **[`Period.minute`](pandas.Period.minute.md#pandas.Period.minute)**
>
> Get the minute component of the Period.

**Examples**

```python
>>> p = pd.Period("2018-03-11 13:03:12.050000")
>>> p.hour
13
```

Period longer than a day

```python
>>> p = pd.Period("2018-03-11", freq="M")
>>> p.hour
0
```
