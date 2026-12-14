[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timedelta.nanoseconds

# pandas.Timedelta.nanoseconds

## `Timedelta.nanoseconds`

Return the number of nanoseconds (n), where 0 <= n < 1 microsecond.

**Returns:**

**int**

Number of nanoseconds.

> **See also**
>
> **[`Timedelta.components`](pandas.Timedelta.components.md#pandas.Timedelta.components)**
>
> Return all attributes with assigned values (i.e. days, hours, minutes, seconds, milliseconds, microseconds, nanoseconds).

**Examples**

**Using string input**

```python
>>> td = pd.Timedelta('1 days 2 min 3 us 42 ns')
```

```python
>>> td.nanoseconds
42
```

**Using integer input**

```python
>>> td = pd.Timedelta(42, unit='ns')
>>> td.nanoseconds
42
```
