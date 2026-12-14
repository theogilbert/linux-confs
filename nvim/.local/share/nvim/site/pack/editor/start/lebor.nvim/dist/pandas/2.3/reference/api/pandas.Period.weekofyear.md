[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Period.weekofyear

# pandas.Period.weekofyear

## `Period.weekofyear`

Get the week of the year on the given Period.

**Returns:**

**int**

> **See also**
>
> **[`Period.dayofweek`](pandas.Period.dayofweek.md#pandas.Period.dayofweek)**
>
> Get the day component of the Period.
>
> **[`Period.weekday`](pandas.Period.weekday.md#pandas.Period.weekday)**
>
> Get the day component of the Period.

**Examples**

```python
>>> p = pd.Period("2018-03-11", "h")
>>> p.weekofyear
10
```

```python
>>> p = pd.Period("2018-02-01", "D")
>>> p.weekofyear
5
```

```python
>>> p = pd.Period("2018-01-06", "D")
>>> p.weekofyear
1
```
