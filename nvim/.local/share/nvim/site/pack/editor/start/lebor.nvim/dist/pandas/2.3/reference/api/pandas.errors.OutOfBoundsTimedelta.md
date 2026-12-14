[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Testing](../testing.md) » pandas.errors.OutOfBoundsTimedelta

# pandas.errors.OutOfBoundsTimedelta

## `exception pandas.errors.OutOfBoundsTimedelta`

Raised when encountering a timedelta value that cannot be represented.

Representation should be within a timedelta64\[ns\].

**Examples**

```python
>>> pd.date_range(start="1/1/1700", freq="B", periods=100000)
Traceback (most recent call last):
OutOfBoundsTimedelta: Cannot cast 139999 days 00:00:00
to unit='ns' without overflow.
```
