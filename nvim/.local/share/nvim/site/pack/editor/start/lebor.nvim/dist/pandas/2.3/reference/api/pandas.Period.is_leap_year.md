[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Period.is_leap_year

# pandas.Period.is_leap_year

## `Period.is_leap_year`

Return True if the period’s year is in a leap year.

**Examples**

```python
>>> period = pd.Period('2022-01', 'M')
>>> period.is_leap_year
False
```

```python
>>> period = pd.Period('2020-01', 'M')
>>> period.is_leap_year
True
```
